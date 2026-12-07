#!/usr/bin/env node

import { existsSync } from "node:fs";
import { homedir } from "node:os";
import { join, resolve } from "node:path";
import { DatabaseSync } from "node:sqlite";
import { fileURLToPath } from "node:url";

const DEFAULT_RECENT_TURNS = 6;
const DEFAULT_THREAD_LIMIT = 10;

function resolveCodexHome(explicitHome) {
	if (explicitHome) return resolve(explicitHome);
	if (process.env.CODEX_HOME) return resolve(process.env.CODEX_HOME);
	return join(process.env.USERPROFILE || homedir(), ".codex");
}

function databasePaths(codexHome) {
	return {
		statePath: join(codexHome, "state_5.sqlite"),
		historyPath: join(codexHome, "thread_history_1.sqlite")
	};
}

function openReadOnly(path) {
	if (!existsSync(path)) throw new Error(`Database not found: ${path}`);
	const db = new DatabaseSync(path, { readOnly: true });
	db.exec("PRAGMA query_only = ON");
	return db;
}

function normalizeCwd(cwd) {
	const value = String(cwd ?? "");
	if (value.startsWith("\\\\?\\UNC\\")) return `\\\\${value.slice(8)}`;
	if (value.startsWith("\\\\?\\")) return value.slice(4);
	return value;
}

function normalizeLimit(value, fallback, name) {
	const parsed = value === undefined ? fallback : Number(value);
	if (!Number.isInteger(parsed) || parsed < 1 || parsed > 100) {
		throw new Error(`${name} must be an integer between 1 and 100`);
	}
	return parsed;
}

function threadByPath(statePath, threadId) {
	const db = openReadOnly(statePath);
	try {
		return db.prepare(`
			SELECT
				id,
				COALESCE(NULLIF(name, ''), '(untitled)') AS name,
				cwd,
				COALESCE(recency_at_ms, updated_at_ms, updated_at * 1000) AS updatedAtMs,
				thread_source AS threadSource,
				agent_role AS agentRole,
				agent_path AS agentPath,
				archived
			FROM threads
			WHERE id = ?
		`).get(threadId);
	} finally {
		db.close();
	}
}

function listRecentThreads({ statePath, limit = DEFAULT_THREAD_LIMIT } = {}) {
	const safeLimit = normalizeLimit(limit, DEFAULT_THREAD_LIMIT, "limit");
	const db = openReadOnly(statePath);
	try {
		return db.prepare(`
			SELECT
				id,
				COALESCE(NULLIF(name, ''), '(untitled)') AS name,
				cwd,
				COALESCE(recency_at_ms, updated_at_ms, updated_at * 1000) AS updatedAtMs
			FROM threads
			WHERE COALESCE(archived, 0) = 0
				AND COALESCE(thread_source, '') = 'user'
				AND COALESCE(agent_role, '') = ''
				AND COALESCE(agent_path, '') = ''
			ORDER BY COALESCE(recency_at_ms, updated_at_ms, updated_at * 1000) DESC
			LIMIT ?
		`).all(safeLimit).map((thread) => ({
			id: thread.id,
			name: thread.name,
			cwd: normalizeCwd(thread.cwd),
			updatedAtMs: Number(thread.updatedAtMs)
		}));
	} finally {
		db.close();
	}
}

function textFromUserMessage(item) {
	const content = Array.isArray(item.content) ? item.content : [];
	return content
		.filter((part) => part && typeof part.text === "string")
		.map((part) => part.text)
		.join("");
}

function textFromAgentMessage(item) {
	return typeof item.text === "string" ? item.text : "";
}

function createContextPreview({
	statePath,
	historyPath,
	threadId,
	recentTurns = DEFAULT_RECENT_TURNS
} = {}) {
	if (typeof threadId !== "string" || threadId.trim() === "") {
		throw new Error("threadId is required");
	}
	const safeRecentTurns = normalizeLimit(recentTurns, DEFAULT_RECENT_TURNS, "recentTurns");
	const thread = threadByPath(statePath, threadId);
	if (!thread) throw new Error(`Thread not found: ${threadId}`);
	const isUserSession = Number(thread.archived) === 0 &&
		thread.threadSource === "user" &&
		!thread.agentRole &&
		!thread.agentPath;
	if (!isUserSession) {
		throw new Error(`Thread is not a non-archived user Codex session: ${threadId}`);
	}

	const db = openReadOnly(historyPath);
	try {
		const totalTurns = Number(db.prepare(`
			SELECT COUNT(*) AS count
			FROM thread_turns
			WHERE thread_id = ?
		`).get(threadId)?.count ?? 0);

		const itemTypeRows = db.prepare(`
			SELECT turn_id AS turnId, item_type AS itemType, COUNT(*) AS count
			FROM thread_items
			WHERE thread_id = ?
			GROUP BY turn_id, item_type
		`).all(threadId);
		const allMessages = db.prepare(`
			SELECT turn_id AS turnId, item_id AS itemId, rollout_ordinal AS ordinal,
				item_type AS itemType, item_json AS itemJson
			FROM thread_items
			WHERE thread_id = ?
				AND item_type IN ('userMessage', 'agentMessage')
			ORDER BY rollout_ordinal ASC
		`).all(threadId);
		const parsedMessages = allMessages.map((message) => {
			const item = JSON.parse(message.itemJson);
			const phase = message.itemType === "agentMessage" && typeof item.phase === "string"
				? item.phase
				: null;
			const role = message.itemType === "userMessage" ? "user" : "assistant";
			const text = role === "user" ? textFromUserMessage(item) : textFromAgentMessage(item);
			const eligible = role === "user" || phase === null || phase === "final_answer";
			return { ...message, phase, role, text, eligible };
		});
		const selectedTurns = db.prepare(`
			SELECT turn_id AS turnId
			FROM thread_turns
			WHERE thread_id = ?
			ORDER BY rollout_ordinal DESC
			LIMIT ?
		`).all(threadId, safeRecentTurns).map((row) => row.turnId);
		const selectedTurnSet = new Set(selectedTurns);
		const suppressed = {
			agentMessages: {
				commentary: parsedMessages.filter(
					(message) => message.turnId && selectedTurnSet.has(message.turnId) &&
						message.role === "assistant" && message.phase === "commentary"
				).length,
				partial_answer: parsedMessages.filter(
					(message) => message.turnId && selectedTurnSet.has(message.turnId) &&
						message.role === "assistant" && message.phase === "partial_answer"
				).length
			}
		};
		const selectedMessages = parsedMessages.filter(
			(message) => message.eligible && selectedTurnSet.has(message.turnId)
		);

		const byRole = {
			user: { messages: 0, chars: 0 },
			assistant: { messages: 0, chars: 0 }
		};
		const messagesDetail = [];
		for (const message of selectedMessages) {
			const { role, text } = message;
			byRole[role].messages += 1;
			byRole[role].chars += text.length;
			messagesDetail.push({
				id: message.itemId,
				role,
				turnId: message.turnId,
				chars: text.length
			});
		}

		const excludedCounts = new Map();
		for (const row of itemTypeRows) {
			if (!selectedTurnSet.has(row.turnId)) continue;
			if (row.itemType === "userMessage" || row.itemType === "agentMessage") continue;
			excludedCounts.set(
				row.itemType,
				(excludedCounts.get(row.itemType) ?? 0) + Number(row.count)
			);
		}
		const excluded = Object.fromEntries(
			[...excludedCounts.entries()].sort(([a], [b]) => a.localeCompare(b))
		);
		const totalChars = byRole.user.chars + byRole.assistant.chars;

		return {
			thread: {
				id: thread.id,
				name: thread.name,
				cwd: normalizeCwd(thread.cwd),
				updatedAtMs: Number(thread.updatedAtMs)
			},
			available: {
				turns: totalTurns,
				userMessages: parsedMessages.filter((row) => row.role === "user").length,
				assistantMessages: parsedMessages.filter(
					(row) => row.role === "assistant" && row.eligible
				).length
			},
			selected: {
				recentTurns: safeRecentTurns,
				turns: selectedTurns.length,
				messages: messagesDetail.length,
				chars: totalChars,
				byRole,
				messagesDetail
			},
			excluded,
			suppressed
		};
	} finally {
		db.close();
	}
}

function loadContextMessages({
	statePath,
	historyPath,
	threadId,
	recentTurns = DEFAULT_RECENT_TURNS
} = {}) {
	if (typeof threadId !== "string" || threadId.trim() === "") {
		throw new Error("threadId is required");
	}
	const safeRecentTurns = normalizeLimit(recentTurns, DEFAULT_RECENT_TURNS, "recentTurns");
	const thread = threadByPath(statePath, threadId);
	if (!thread) throw new Error(`Thread not found: ${threadId}`);
	const isUserSession = Number(thread.archived) === 0 &&
		thread.threadSource === "user" &&
		!thread.agentRole &&
		!thread.agentPath;
	if (!isUserSession) {
		throw new Error(`Thread is not a non-archived user Codex session: ${threadId}`);
	}

	const db = openReadOnly(historyPath);
	try {
		const selectedTurns = db.prepare(`
			SELECT turn_id AS turnId
			FROM thread_turns
			WHERE thread_id = ?
			ORDER BY rollout_ordinal DESC
			LIMIT ?
		`).all(threadId, safeRecentTurns).map((row) => row.turnId);
		const selectedTurnSet = new Set(selectedTurns);
		const rows = db.prepare(`
			SELECT turn_id AS turnId, item_id AS itemId, rollout_ordinal AS ordinal,
				item_type AS itemType, item_json AS itemJson
			FROM thread_items
			WHERE thread_id = ?
				AND item_type IN ('userMessage', 'agentMessage')
			ORDER BY rollout_ordinal ASC
		`).all(threadId);

		return rows.flatMap((row) => {
			if (!selectedTurnSet.has(row.turnId)) return [];
			const item = JSON.parse(row.itemJson);
			const role = row.itemType === "userMessage" ? "user" : "assistant";
			const phase = role === "assistant" && typeof item.phase === "string" ? item.phase : null;
			if (role === "assistant" && phase !== null && phase !== "final_answer") return [];
			return [{
				id: row.itemId,
				role,
				turnId: row.turnId,
				text: role === "user" ? textFromUserMessage(item) : textFromAgentMessage(item)
			}];
		});
	} finally {
		db.close();
	}
}

function formatTimestamp(value) {
	const millis = Number(value);
	if (!Number.isFinite(millis) || millis <= 0) return "unknown";
	return new Date(millis).toLocaleString("zh-CN", { hour12: false });
}

function renderThreadList(threads) {
	if (threads.length === 0) return "No non-archived user Codex threads found.";
	const lines = [`Codex user threads: ${threads.length}`, ""];
	for (const [index, thread] of threads.entries()) {
		lines.push(`${index + 1}. ${thread.name}`);
		lines.push(`   ID: ${thread.id}`);
		lines.push(`   Updated: ${formatTimestamp(thread.updatedAtMs)}`);
		lines.push(`   CWD: ${thread.cwd || "(unknown)"}`);
	}
	return lines.join("\n");
}

function tsvField(value) {
	return String(value ?? "").replace(/[\t\r\n]+/g, " ").trim();
}

function renderThreadListTsv(threads) {
	return threads.map((thread) => [
		tsvField(thread.id),
		tsvField(thread.name),
		tsvField(Number.isFinite(thread.updatedAtMs)
			? new Date(thread.updatedAtMs).toISOString()
			: ""),
		tsvField(thread.cwd)
	].join("\t")).join("\n");
}

function renderContextPreview(preview) {
	const lines = [
		`Thread: ${preview.thread.name}`,
		`ID: ${preview.thread.id}`,
		`CWD: ${preview.thread.cwd || "(unknown)"}`,
		`Updated: ${formatTimestamp(preview.thread.updatedAtMs)}`,
		"",
		`Available: ${preview.available.turns} turns, ` +
			`${preview.available.userMessages} user messages, ` +
			`${preview.available.assistantMessages} assistant messages`,
		`Selected: ${preview.selected.turns} turns, ${preview.selected.messages} messages, ` +
			`${preview.selected.chars} chars`,
		`  user: ${preview.selected.byRole.user.messages} messages, ` +
			`${preview.selected.byRole.user.chars} chars`,
		`  assistant: ${preview.selected.byRole.assistant.messages} messages, ` +
			`${preview.selected.byRole.assistant.chars} chars`
	];

	const excludedEntries = Object.entries(preview.excluded);
	if (excludedEntries.length > 0) {
		lines.push("", "Excluded item types:");
		for (const [type, count] of excludedEntries) lines.push(`  ${type}: ${count}`);
	}
	const suppressedEntries = Object.entries(preview.suppressed.agentMessages)
		.filter(([, count]) => count > 0);
	if (suppressedEntries.length > 0) {
		lines.push("", "Suppressed assistant message phases:");
		for (const [phase, count] of suppressedEntries) lines.push(`  ${phase}: ${count}`);
	}

	lines.push("", "Selected message metadata:");
	for (const [index, message] of preview.selected.messagesDetail.entries()) {
		lines.push(
			`  ${index + 1}. ${message.role} | turn=${message.turnId} | chars=${message.chars}`
		);
	}
	lines.push("", "Message bodies were not printed, uploaded, or sent to any model.");
	return lines.join("\n");
}

function parseOptions(args) {
	const options = {
		json: false,
		tsv: false,
		limit: DEFAULT_THREAD_LIMIT,
		recentTurns: DEFAULT_RECENT_TURNS,
		codexHome: undefined,
		positionals: []
	};

	for (let index = 0; index < args.length; index += 1) {
		const arg = args[index];
		if (arg === "--json") {
			options.json = true;
		} else if (arg === "--tsv") {
			options.tsv = true;
		} else if (arg === "--limit") {
			options.limit = args[++index];
		} else if (arg === "--recent-turns") {
			options.recentTurns = args[++index];
		} else if (arg === "--codex-home") {
			options.codexHome = args[++index];
		} else if (arg === "--help" || arg === "-h") {
			options.help = true;
		} else {
			options.positionals.push(arg);
		}
	}
	return options;
}

function usage() {
	return `Codex context probe (read-only)

Usage:
  node probe.mjs list [--limit N] [--json|--tsv] [--codex-home PATH]
  node probe.mjs inspect THREAD_ID [--recent-turns N] [--json] [--codex-home PATH]

Defaults:
  CODEX_HOME: ${resolveCodexHome()}
  --limit: ${DEFAULT_THREAD_LIMIT}
  --recent-turns: ${DEFAULT_RECENT_TURNS}

This tool prints metadata only. It never prints message bodies and never calls a model.`;
}

function runCli(argv) {
	const options = parseOptions(argv);
	if (options.help) {
		console.log(usage());
		return;
	}

	const command = options.positionals[0];
	const codexHome = resolveCodexHome(options.codexHome);
	const paths = databasePaths(codexHome);

	if (command === "list") {
		const threads = listRecentThreads({
			statePath: paths.statePath,
			limit: options.limit
		});
		const output = options.json
			? JSON.stringify(threads, null, 2)
			: options.tsv
				? renderThreadListTsv(threads)
				: renderThreadList(threads);
		console.log(output);
		return;
	}

	if (command === "inspect") {
		const threadId = options.positionals[1];
		if (!threadId) throw new Error("inspect requires THREAD_ID");
		const preview = createContextPreview({
			statePath: paths.statePath,
			historyPath: paths.historyPath,
			threadId,
			recentTurns: options.recentTurns
		});
		console.log(options.json
			? JSON.stringify(preview, null, 2)
			: renderContextPreview(preview));
		return;
	}

	throw new Error(`Unknown command: ${command ?? "(missing)"}\n\n${usage()}`);
}

const isMain = process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url);
if (isMain) {
	try {
		runCli(process.argv.slice(2));
	} catch (error) {
		console.error(`codex-context-probe: ${error.message}`);
		process.exitCode = 1;
	}
}

export {
	createContextPreview,
	databasePaths,
	formatTimestamp,
	listRecentThreads,
	loadContextMessages,
	normalizeCwd,
	renderContextPreview,
	renderThreadList,
	renderThreadListTsv,
	resolveCodexHome,
	runCli
};
