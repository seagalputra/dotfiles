/**
 * Rex task naming extension.
 *
 * When Pi runs inside a Rex terminal (REX_BLOCK is set), names the Rex session
 * (kebab-case, 2-4 words) and the window (tab) holding this pane (Title Case)
 * after the first substantive user prompt. Existing meaningful labels are
 * kept; generated defaults such as "Window 51be29a5" or "Session ..." are
 * replaced.
 */

import { existsSync, readdirSync } from "node:fs";
import { homedir } from "node:os";
import path from "node:path";
import type { UserMessage } from "@earendil-works/pi-ai";
import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";

interface InspectBlock {
	block_id?: string;
}

interface InspectWindow {
	window_id: string;
	label?: string;
	focused_block_id?: string;
	layers?: { blocks?: InspectBlock[] }[];
}

interface InspectSession {
	session_id: string;
	label?: string;
	active_window_id?: string;
	windows?: InspectWindow[];
}

const LABEL_SYSTEM_PROMPT = `You name coding-agent sessions. Given the user's first request and working directory, reply with ONLY a short task label: 2 to 4 lowercase English words joined by hyphens (kebab-case). Name the task or project. No quotes, punctuation, or explanation. Never reply with generic labels like session, chat, task, or pi.`;

const GREETING = /^(hi|hello|hey|yo|sup|hiya|thanks|thank you|ok|okay|continue|go on|yes|no)\b[\s!.?]*$/i;

const STOP_WORDS = new Set([
	"the", "and", "for", "with", "that", "this", "from", "into", "your", "you", "please",
	"can", "make", "use", "using", "about", "when", "what", "how", "why", "are", "was",
	"were", "have", "has", "had", "not", "but", "all", "any", "our", "its", "it", "to",
	"of", "in", "on", "at", "by", "as", "is", "be", "or", "an", "a", "more", "also",
	"mentioned", "want", "need", "should", "would", "could", "will", "just", "like",
]);

const GENERIC_WORDS = new Set(["session", "chat", "task", "untitled", "new", "pi"]);

const attempted = new Set<string>();

function findRexBinary(): string | null {
	const binDir = process.env.REX_BIN_DIR;
	if (binDir) {
		const candidate = path.join(binDir, "rex");
		if (existsSync(candidate)) return candidate;
	}

	const versionsDir = path.join(
		homedir(),
		"Library/Application Support/com.superlogical.rex/RexServer/Versions",
	);
	try {
		for (const entry of readdirSync(versionsDir).sort().reverse()) {
			const candidate = path.join(versionsDir, entry, "Rex Server.app/Contents/MacOS/rex");
			if (existsSync(candidate)) return candidate;
		}
	} catch {
		// No installed Rex versions found.
	}
	return null;
}

async function runRex(
	pi: ExtensionAPI,
	bin: string,
	args: string[],
): Promise<string | null> {
	try {
		const result = await pi.exec(bin, args, { timeout: 10_000 });
		return result.code === 0 ? result.stdout : null;
	} catch {
		return null;
	}
}

function isDefaultSessionLabel(label: string | undefined): boolean {
	const value = (label ?? "").trim();
	return value === "" || /^(session|sessions|new session|untitled|chat|pi|cli|shell|zsh|bash|fish|default)([\s\-_]*[0-9a-f\-]{2,})?$/i.test(value);
}

function isDefaultWindowLabel(label: string | undefined): boolean {
	const value = (label ?? "").trim();
	return (
		value === "" ||
		/^window\s+[0-9a-f]{8}$/i.test(value) ||
		/^(window|tab)([\s\-_]*[0-9a-f\-]{2,})?$/i.test(value)
	);
}

function windowForBlock(session: InspectSession, blockId: string): InspectWindow | undefined {
	const windows = session.windows ?? [];
	const direct = windows.find((window) => window.focused_block_id === blockId);
	if (direct) return direct;

	const containing = windows.find((window) =>
		(window.layers ?? []).some((layer) =>
			(layer.blocks ?? []).some((block) => block.block_id === blockId),
		),
	);
	if (containing) return containing;

	return windows.find((window) => window.window_id === session.active_window_id);
}

function withTimeout<T>(promise: Promise<T>, timeoutMs: number): Promise<T> {
	return new Promise<T>((resolve, reject) => {
		const timer = setTimeout(() => reject(new Error("timeout")), timeoutMs);
		promise.then(
			(value) => {
				clearTimeout(timer);
				resolve(value);
			},
			(error) => {
				clearTimeout(timer);
				reject(error);
			},
		);
	});
}

async function labelFromModel(
	ctx: ExtensionContext,
	prompt: string,
): Promise<string | null> {
	const model = ctx.model;
	if (!model) return null;
	try {
		if (!ctx.modelRegistry.hasConfiguredAuth(model)) return null;

		const message: UserMessage = {
			role: "user",
			content: [
				{
					type: "text",
					text: `Working directory: ${ctx.cwd}\nFirst request: ${prompt.slice(0, 1500)}`,
				},
			],
			timestamp: Date.now(),
		};

		const response = await withTimeout(
			ctx.modelRegistry.complete(
				model,
				{ systemPrompt: LABEL_SYSTEM_PROMPT, messages: [message] },
				{ maxTokens: 64 },
			),
			20_000,
		);

		const text = response.content
			.filter((part): part is { type: "text"; text: string } => part.type === "text")
			.map((part) => part.text)
			.join(" ");
		return text.trim() || null;
	} catch {
		return null;
	}
}

function sanitizeLabel(raw: string | null, fallbackSource: string): string {
	let words = (raw ?? "")
		.split(/\r?\n/)[0]
		.toLowerCase()
		.split(/[^a-z0-9]+/)
		.filter(Boolean)
		.filter((word) => !GENERIC_WORDS.has(word))
		.slice(0, 4);

	if (words.length === 0) {
		words = fallbackSource
			.toLowerCase()
			.split(/[^a-z0-9]+/)
			.filter((word) => word.length >= 3 && !STOP_WORDS.has(word) && !/^\d+$/.test(word))
			.slice(0, 3);
	}

	if (words.length === 0) words = ["new", "task"];
	return words.slice(0, 4).join("-");
}

function titleize(label: string): string {
	return label
		.split("-")
		.filter(Boolean)
		.map((word) => word[0].toUpperCase() + word.slice(1))
		.join(" ");
}

async function renameTask(
	pi: ExtensionAPI,
	ctx: ExtensionContext,
	prompt: string,
): Promise<void> {
	const blockId = process.env.REX_BLOCK;
	if (!blockId) return;

	const bin = findRexBinary();
	if (!bin) return;

	const inspectOutput = await runRex(pi, bin, ["session", "inspect", "--json"]);
	if (!inspectOutput) return;

	let session: InspectSession;
	try {
		session = JSON.parse(inspectOutput) as InspectSession;
	} catch {
		return;
	}

	const window = windowForBlock(session, blockId);
	const needsSession = isDefaultSessionLabel(session.label);
	const needsWindow = window ? isDefaultWindowLabel(window.label) : false;
	if (!needsSession && !needsWindow) return;

	const rawLabel = await labelFromModel(ctx, prompt);
	const label = sanitizeLabel(rawLabel, prompt);

	if (needsSession && session.session_id) {
		await runRex(pi, bin, ["session", "rename", session.session_id, label]);
	}
	if (needsWindow && window?.window_id) {
		await runRex(pi, bin, ["window", "rename", window.window_id, titleize(label)]);
	}
}

export default function rexTaskName(pi: ExtensionAPI) {
	pi.on("before_agent_start", async (event, ctx) => {
		if (event.messageType !== "user") return;
		if (!process.env.REX_BLOCK) return;

		const prompt = (event.prompt ?? "").trim();
		if (prompt.length < 6 || GREETING.test(prompt)) return;

		const sessionId = ctx.sessionManager.getSessionId();
		const key = `${process.env.REX_BLOCK}:${sessionId}`;
		if (attempted.has(key)) return;
		attempted.add(key);

		// Fire and forget so naming never delays the agent's first response.
		void renameTask(pi, ctx, prompt).catch(() => {});
	});
}
