/**
 * Minimal footer + /usage command.
 *
 * Replaces Pi's built-in footer with a slim version that keeps the path,
 * git branch, session name, model, and extension statuses, but drops the
 * token / cost / context usage line. The `github-pr` status is shown on the
 * same line as the project path; other statuses go on a line below. Usage is
 * shown on demand via /usage as a bottom sheet.
 */

import { isAbsolute, relative, resolve, sep } from "node:path";
import { matchesKey, truncateToWidth, visibleWidth } from "@earendil-works/pi-tui";
import type { Theme } from "@earendil-works/pi-coding-agent";
import type { ExtensionAPI, ExtensionContext, ReadonlyFooterDataProvider } from "@earendil-works/pi-coding-agent";

interface UsageTotals {
	input: number;
	output: number;
	cacheRead: number;
	cacheWrite: number;
	cost: number;
}

interface UsageSummary {
	model: string;
	provider: string | undefined;
	totals: UsageTotals;
	promptTokens: number;
	cacheHitRate: number | undefined;
	totalTokens: number;
	contextPercent: string;
	contextWindow: number;
	contextTokens: number | null;
}

function formatTokens(count: number): string {
	if (count < 1000) return count.toString();
	if (count < 10000) return `${(count / 1000).toFixed(1)}k`;
	if (count < 1000000) return `${Math.round(count / 1000)}k`;
	if (count < 10000000) return `${(count / 1000000).toFixed(1)}M`;
	return `${Math.round(count / 1000000)}M`;
}

function formatCwd(cwd: string, home: string | undefined): string {
	if (!home) return cwd;
	const resolvedCwd = resolve(cwd);
	const resolvedHome = resolve(home);
	const rel = relative(resolvedHome, resolvedCwd);
	const inside = rel === "" || (rel !== ".." && !rel.startsWith(`..${sep}`) && !isAbsolute(rel));
	if (!inside) return cwd;
	return rel === "" ? "~" : `~${sep}${rel}`;
}

function sanitizeStatusText(text: string): string {
	return text
		.replace(/[\r\n\t]/g, " ")
		.replace(/ +/g, " ")
		.trim();
}

function collectUsage(ctx: ExtensionContext): UsageSummary {
	const totals: UsageTotals = { input: 0, output: 0, cacheRead: 0, cacheWrite: 0, cost: 0 };
	let cacheHitRate: number | undefined;
	const add = (u: {
		input: number;
		output: number;
		cacheRead: number;
		cacheWrite: number;
		cost: { total: number };
	}) => {
		totals.input += u.input;
		totals.output += u.output;
		totals.cacheRead += u.cacheRead;
		totals.cacheWrite += u.cacheWrite;
		totals.cost += u.cost.total;
	};

	for (const entry of ctx.sessionManager.getEntries()) {
		if (entry.type === "usage") {
			add(entry.usage);
		} else if (entry.type === "message" && entry.message.role === "assistant") {
			const usage = entry.message.usage;
			add(usage);
			const promptTokens = usage.input + usage.cacheRead + usage.cacheWrite;
			if (promptTokens > 0) cacheHitRate = (usage.cacheRead / promptTokens) * 100;
		} else if (entry.type === "message" && entry.message.role === "toolResult" && entry.message.usage) {
			add(entry.message.usage);
		} else if ((entry.type === "branch_summary" || entry.type === "compaction") && entry.usage) {
			add(entry.usage);
		}
	}

	const promptTokens = totals.input + totals.cacheRead + totals.cacheWrite;
	const totalTokens = promptTokens + totals.output;
	const context = ctx.getContextUsage();
	const contextWindow = context?.contextWindow ?? ctx.model?.contextWindow ?? 0;
	const contextPercent =
		context?.percent !== null && context?.percent !== undefined
			? context.percent.toFixed(1)
			: "?";

	return {
		model: ctx.model?.id ?? "no-model",
		provider: ctx.model?.provider,
		totals,
		promptTokens,
		cacheHitRate,
		totalTokens,
		contextPercent,
		contextWindow,
		contextTokens: context?.tokens ?? null,
	};
}

function modelLabel(ctx: ExtensionContext, footerData: ReadonlyFooterDataProvider): string {
	const model = ctx.model;
	let label = model?.id || "no-model";
	if (model?.reasoning) {
		const level = ctx.thinkingLevel || "off";
		label += level === "off" ? " • thinking off" : ` • ${level}`;
	}
	if (model && footerData.getAvailableProviderCount() > 1) {
		label = `(${model.provider}) ${label}`;
	}
	return label;
}

class UsageSheet {
	private theme: Theme;
	private summary: UsageSummary;
	private done: (result: void) => void;

	constructor(theme: Theme, summary: UsageSummary, done: (result: void) => void) {
		this.theme = theme;
		this.summary = summary;
		this.done = done;
	}

	handleInput(data: string): void {
		if (matchesKey(data, "escape") || matchesKey(data, "return") || data === "q") {
			this.done();
		}
	}

	invalidate(): void {}

	render(width: number): string[] {
		const th = this.theme;
		const s = this.summary;
		const innerW = Math.max(20, width - 2);
		const border = th.fg("border", "─".repeat(width));

		const padRight = (content: string): string => {
			const truncated = truncateToWidth(content, innerW, "");
			const pad = " ".repeat(Math.max(0, innerW - visibleWidth(truncated)));
			return " " + truncated + pad + " ";
		};
		const label = (text: string, size = 10) => th.fg("dim", text.padEnd(size));
		const num = (n: number) => n.toLocaleString();

		const { input, output, cacheRead, cacheWrite, cost } = s.totals;
		const uncached = input + cacheWrite;

		const lines: string[] = [];
		lines.push(border);

		const title = th.bold(th.fg("accent", "Session Usage"));
		const hint = th.fg("dim", "Enter / Esc to close");
		const gap = Math.max(1, innerW - visibleWidth(title) - visibleWidth(hint));
		lines.push(padRight(title + " ".repeat(gap) + hint));
		lines.push(border);

		const modelText = s.provider ? `${s.provider}/${s.model}` : s.model;
		lines.push(padRight(`${label("Model")}${modelText}`));
		lines.push(padRight(""));

		const tokenLines: string[] = [];
		tokenLines.push(th.bold("Tokens"));
		tokenLines.push(`  ${label("Input")}${num(s.promptTokens)}`);
		if (s.promptTokens > 0 && (cacheRead > 0 || cacheWrite > 0)) {
			const hit =
				s.cacheHitRate !== undefined ? ` ${th.fg("dim", `(${s.cacheHitRate.toFixed(1)}%)`)}` : "";
			tokenLines.push(`  ${label("Cached")}${num(cacheRead)}${hit}`);
			const written = cacheWrite > 0 ? ` ${th.fg("dim", `(${num(cacheWrite)} written)`)}` : "";
			tokenLines.push(`  ${label("Uncached")}${num(uncached)}${written}`);
		}
		tokenLines.push(`  ${label("Output")}${num(output)}`);
		tokenLines.push(`  ${label("Total")}${num(s.totalTokens)}`);

		const ctxLine =
			s.contextPercent === "?"
				? `?/${formatTokens(s.contextWindow)}`
				: `${s.contextPercent}% / ${formatTokens(s.contextWindow)}`;
		const otherLines: string[] = [];
		otherLines.push(th.bold("Cost"));
		otherLines.push(`  ${label("Total")}$${cost.toFixed(3)}`);
		otherLines.push("");
		otherLines.push(th.bold("Context"));
		otherLines.push(`  ${label("Used")}${ctxLine}`);
		if (s.contextTokens !== null) {
			otherLines.push(`  ${label("Tokens")}${num(s.contextTokens)} in context`);
		}

		if (width >= 72) {
			const colGap = 4;
			const colW = Math.floor((innerW - colGap) / 2);
			const cell = (content: string): string => {
				const truncated = truncateToWidth(content, colW, "");
				return truncated + " ".repeat(Math.max(0, colW - visibleWidth(truncated)));
			};
			const maxRows = Math.max(tokenLines.length, otherLines.length);
			for (let i = 0; i < maxRows; i++) {
				const left = cell(tokenLines[i] ?? "");
				const right = cell(otherLines[i] ?? "");
				lines.push(padRight(left + " ".repeat(colGap) + right));
			}
		} else {
			for (const line of tokenLines) lines.push(padRight(line));
			lines.push(padRight(""));
			for (const line of otherLines) lines.push(padRight(line));
		}

		lines.push(border);
		return lines;
	}
}

export default function usageExtension(pi: ExtensionAPI) {
	pi.on("session_start", async (_event, ctx) => {
		if (ctx.mode !== "tui") return;

		ctx.ui.setFooter((tui, theme, footerData) => {
			const unsub = footerData.onBranchChange(() => tui.requestRender());

			return {
				dispose: unsub,
				invalidate() {},
				render(width: number): string[] {
					const lines: string[] = [];

					let pwd = formatCwd(
						ctx.sessionManager.getCwd(),
						process.env.HOME || process.env.USERPROFILE,
					);
					const branch = footerData.getGitBranch();
					if (branch) pwd = `${pwd} (${branch})`;
					const sessionName = ctx.sessionManager.getSessionName();
					if (sessionName) pwd = `${pwd} • ${sessionName}`;

					const statuses = footerData.getExtensionStatuses();
					const left = theme.fg("dim", pwd);
					const leftW = visibleWidth(left);
					const rightText = modelLabel(ctx, footerData);
					const rightW = visibleWidth(rightText);
					const model = theme.fg("dim", rightText);

					// Show the PR status inline, to the right of the project path.
					const prText = statuses.get("github-pr");
					const pr = prText ? sanitizeStatusText(prText) : "";
					let prInline = false;

					if (pr) {
						const gap = theme.fg("dim", " | ");
						const gapW = visibleWidth(gap);
						const combined = left + gap + pr;
						const combinedW = visibleWidth(combined);
						if (combinedW + 2 + rightW <= width) {
							prInline = true;
							const pad = " ".repeat(Math.max(1, width - combinedW - rightW));
							lines.push(combined + pad + model);
						} else {
							// Keep the model label and shrink the PR segment to what fits.
							const maxPrWidth = width - leftW - gapW - rightW - 1;
							if (maxPrWidth >= 12) {
								prInline = true;
								const shortPr = truncateToWidth(pr, maxPrWidth, theme.fg("dim", "..."));
								const lineLeft = left + gap + shortPr;
								const pad = " ".repeat(
									Math.max(1, width - visibleWidth(lineLeft) - rightW),
								);
								lines.push(lineLeft + pad + model);
							} else if (leftW + 2 + rightW <= width) {
								const pad = " ".repeat(Math.max(1, width - leftW - rightW));
								lines.push(left + pad + model);
							} else {
								lines.push(
									truncateToWidth(
										left + " " + model,
										width,
										theme.fg("dim", "..."),
									),
								);
							}
						}
					} else if (leftW + 2 + rightW <= width) {
						const pad = " ".repeat(Math.max(1, width - leftW - rightW));
						lines.push(left + pad + model);
					} else {
						lines.push(
							truncateToWidth(
								left + " " + model,
								width,
								theme.fg("dim", "..."),
							),
						);
					}

					const statusParts = Array.from(statuses.entries())
						.filter(([key]) => !(prInline && key === "github-pr"))
						.sort(([a], [b]) => a.localeCompare(b))
						.map(([, text]) => sanitizeStatusText(text));
					if (statusParts.length > 0) {
						lines.push(
							truncateToWidth(statusParts.join(" "), width, theme.fg("dim", "...")),
						);
					}

					return lines;
				},
			};
		});
	});

	pi.registerCommand("usage", {
		description: "Show token usage, cost, and context usage for this session",
		handler: async (_args, ctx) => {
			const summary = collectUsage(ctx);
			if (ctx.mode === "tui" && ctx.hasUI) {
				await ctx.ui.custom<void>(
					(_tui, theme, _keybindings, done) => new UsageSheet(theme, summary, done) as never,
					{
						overlay: true,
						overlayOptions: { anchor: "bottom-center", width: "100%" },
					},
				);
			} else {
				const s = summary;
				const text = `Usage: in ${s.promptTokens} / out ${s.totals.output} / total ${s.totalTokens} tokens, $${s.totals.cost.toFixed(3)}, context ${s.contextPercent}% of ${formatTokens(s.contextWindow)}`;
				ctx.ui.notify(text, "info");
			}
		},
	});
}
