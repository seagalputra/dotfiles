/**
 * GitHub PR status extension.
 *
 * Publishes the pull request for the current branch as the `github-pr` footer
 * status. The `usage.ts` footer renders it on the same line as the project
 * path. Detection uses the GitHub CLI (`gh`) in the session cwd. The PR is
 * refreshed on session start, when the agent settles, and after commands that
 * can change it (`git push/checkout/switch/branch`, `gh pr ...`).
 *
 * `/pr-link <number|url>` pins the session to a specific PR. The pin is
 * stored as a custom session entry, so it survives resume and does not enter
 * the LLM context. `/pr-link off` clears the pin and returns to auto-detection.
 */

import { hyperlink } from "@earendil-works/pi-tui";
import type { ExtensionAPI, ExtensionContext, Theme } from "@earendil-works/pi-coding-agent";

interface PrInfo {
	number: number;
	url: string;
	title: string;
	state: string;
	isDraft: boolean;
}

type PersistedPin = { pinned: true; pr: PrInfo } | { pinned: false };

const ENTRY_TYPE = "github-pr";
const STATUS_KEY = "github-pr";
const PR_FIELDS = "number,url,title,state,isDraft";
const GH_TIMEOUT_MS = 8_000;
const PR_RELATED_COMMAND = /\b(?:gh\s+pr\s+\w+|git\s+(?:push|checkout|switch|branch))\b/;
const NO_PR_ERROR =
	/no pull requests? found|no open pull requests|not a git repository|none of the git remotes|must be run from within a git repository|not a GitHub repository/i;

function parsePr(stdout: string): PrInfo | undefined {
	try {
		const raw = JSON.parse(stdout) as Record<string, unknown>;
		if (typeof raw.number !== "number" || typeof raw.url !== "string") return undefined;
		return {
			number: raw.number,
			url: raw.url,
			title: typeof raw.title === "string" ? raw.title : "",
			state: typeof raw.state === "string" ? raw.state.toUpperCase() : "OPEN",
			isDraft: raw.isDraft === true,
		};
	} catch {
		return undefined;
	}
}

function parsePrRef(arg: string): { number: number; ref: string } | undefined {
	const urlMatch = arg.match(/^https?:\/\/[^/\s]+\/[^/\s]+\/[^/\s]+\/pull\/(\d+)(?:[/?#].*)?$/);
	if (urlMatch) {
		return { number: Number(urlMatch[1]), ref: arg };
	}
	const numMatch = arg.match(/^#?(\d+)$/);
	if (numMatch) {
		const number = Number(numMatch[1]);
		return number > 0 ? { number, ref: String(number) } : undefined;
	}
	return undefined;
}

function samePr(a: PrInfo | undefined, b: PrInfo | undefined): boolean {
	if (a === b) return true;
	if (!a || !b) return false;
	return (
		a.number === b.number &&
		a.url === b.url &&
		a.title === b.title &&
		a.state === b.state &&
		a.isDraft === b.isDraft
	);
}

function formatPrStatus(pr: PrInfo, theme: Theme): string {
	return hyperlink(theme.fg("accent", `#${pr.number}`), pr.url);
}

export default function githubPr(pi: ExtensionAPI) {
	let current: PrInfo | undefined;
	let pinnedNumber: number | undefined;
	let refreshSeq = 0;

	function applyStatus(ctx: ExtensionContext): void {
		if (ctx.mode !== "tui") return;
		ctx.ui.setStatus(
			STATUS_KEY,
			current ? formatPrStatus(current, ctx.ui.theme) : undefined,
		);
	}

	function setCurrent(next: PrInfo | undefined, ctx: ExtensionContext): void {
		if (samePr(current, next)) return;
		current = next;
		applyStatus(ctx);
	}

	async function refresh(ctx: ExtensionContext): Promise<void> {
		const seq = ++refreshSeq;
		const args =
			pinnedNumber !== undefined
				? ["pr", "view", String(pinnedNumber), "--json", PR_FIELDS]
				: ["pr", "view", "--json", PR_FIELDS];

		let result;
		try {
			result = await pi.exec("gh", args, { cwd: ctx.cwd, timeout: GH_TIMEOUT_MS });
		} catch {
			return;
		}
		if (seq !== refreshSeq) return;

		if (result.code === 0) {
			const pr = parsePr(result.stdout);
			if (pr) setCurrent(pr, ctx);
			return;
		}

		// Only clear when gh definitively says there is no PR for this branch.
		// Network/auth failures keep the last known PR visible.
		if (pinnedNumber === undefined && NO_PR_ERROR.test(`${result.stderr}\n${result.stdout}`)) {
			setCurrent(undefined, ctx);
		}
	}

	function restore(ctx: ExtensionContext): void {
		pinnedNumber = undefined;
		current = undefined;
		for (const entry of ctx.sessionManager.getBranch()) {
			if (entry.type !== "custom" || entry.customType !== ENTRY_TYPE) continue;
			const data = entry.data as Partial<PersistedPin> | undefined;
			if (data?.pinned === true && data.pr && typeof data.pr.number === "number") {
				const pr = data.pr;
				if (
					typeof pr.url === "string" &&
					typeof pr.title === "string" &&
					typeof pr.state === "string"
				) {
					pinnedNumber = pr.number;
					current = { ...pr, isDraft: pr.isDraft === true };
				}
			} else if (data?.pinned === false) {
				pinnedNumber = undefined;
				current = undefined;
			}
		}
	}

	pi.registerCommand("pr-link", {
		description: "Pin this session to a GitHub PR by number or URL, or pass 'off' to clear",
		handler: async (args, ctx) => {
			const arg = args.trim();
			if (!arg) {
				if (current) {
					const mode = pinnedNumber !== undefined ? "Pinned" : "Detected";
					const draft = current.isDraft ? ", draft" : "";
					ctx.ui.notify(
						`${mode} PR #${current.number} (${current.state}${draft}) ${current.url}`,
						"info",
					);
				} else {
					ctx.ui.notify(
						"No PR linked to this session. Use /pr-link <number|url> to pin one.",
						"info",
					);
				}
				return;
			}

			if (/^(off|clear|none|unlink)$/i.test(arg)) {
				pinnedNumber = undefined;
				pi.appendEntry(ENTRY_TYPE, { pinned: false } satisfies PersistedPin);
				setCurrent(undefined, ctx);
				ctx.ui.notify("PR link cleared", "info");
				void refresh(ctx);
				return;
			}

			const ref = parsePrRef(arg);
			if (!ref) {
				ctx.ui.notify("Usage: /pr-link <number|url> or /pr-link off", "warning");
				return;
			}

			let result;
			try {
				result = await pi.exec("gh", ["pr", "view", ref.ref, "--json", PR_FIELDS], {
					cwd: ctx.cwd,
					timeout: GH_TIMEOUT_MS,
				});
			} catch {
				ctx.ui.notify("Could not run gh to resolve the PR", "error");
				return;
			}
			if (result.code !== 0) {
				const detail = result.stderr.trim() || `gh exited with code ${result.code}`;
				ctx.ui.notify(`Could not link PR: ${detail}`, "error");
				return;
			}

			const pr = parsePr(result.stdout);
			if (!pr) {
				ctx.ui.notify("Could not parse the PR from gh output", "error");
				return;
			}

			pinnedNumber = ref.number;
			pi.appendEntry(ENTRY_TYPE, { pinned: true, pr } satisfies PersistedPin);
			setCurrent(pr, ctx);
			ctx.ui.notify(`Linked PR #${pr.number} to this session`, "info");
		},
	});

	pi.on("session_start", async (_event, ctx) => {
		restore(ctx);
		applyStatus(ctx);
		void refresh(ctx);
	});

	pi.on("session_shutdown", async (_event, ctx) => {
		refreshSeq++;
		if (ctx.mode === "tui") ctx.ui.setStatus(STATUS_KEY, undefined);
	});

	pi.on("agent_settled", async (_event, ctx) => {
		void refresh(ctx);
	});

	pi.on("tool_result", async (event, ctx) => {
		if (event.toolName !== "bash") return;
		const input = event.input as { command?: unknown } | undefined;
		const command = typeof input?.command === "string" ? input.command : "";
		if (PR_RELATED_COMMAND.test(command)) void refresh(ctx);
	});
}
