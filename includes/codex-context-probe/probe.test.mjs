import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync } from "node:fs";
import { DatabaseSync } from "node:sqlite";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const probePath = new URL("./probe.mjs", import.meta.url);
const probeFilePath = fileURLToPath(probePath);

function createFixture() {
	const root = mkdtempSync(join(tmpdir(), "codex-context-probe-"));
	const statePath = join(root, "state_5.sqlite");
	const historyPath = join(root, "thread_history_1.sqlite");
	const state = new DatabaseSync(statePath);
	state.exec(`
		CREATE TABLE threads (
			id TEXT PRIMARY KEY,
			rollout_path TEXT NOT NULL,
			created_at INTEGER NOT NULL,
			updated_at INTEGER NOT NULL,
			source TEXT NOT NULL,
			model_provider TEXT NOT NULL,
			cwd TEXT NOT NULL,
			title TEXT NOT NULL,
			sandbox_policy TEXT NOT NULL,
			approval_mode TEXT NOT NULL,
			tokens_used INTEGER NOT NULL DEFAULT 0,
			has_user_event INTEGER NOT NULL DEFAULT 0,
			archived INTEGER NOT NULL DEFAULT 0,
			archived_at INTEGER,
			git_sha TEXT,
			git_branch TEXT,
			git_origin_url TEXT,
			cli_version TEXT NOT NULL DEFAULT '',
			first_user_message TEXT NOT NULL DEFAULT '',
			agent_nickname TEXT,
			agent_role TEXT,
			memory_mode TEXT NOT NULL DEFAULT 'enabled',
			model TEXT,
			reasoning_effort TEXT,
			agent_path TEXT,
			created_at_ms INTEGER,
			updated_at_ms INTEGER,
			thread_source TEXT,
			preview TEXT NOT NULL DEFAULT '',
			recency_at INTEGER NOT NULL DEFAULT 0,
			recency_at_ms INTEGER NOT NULL DEFAULT 0,
			history_mode TEXT NOT NULL DEFAULT 'legacy',
			name TEXT,
			is_pinned INTEGER NOT NULL DEFAULT 0
		);
	`);

	const insertThread = state.prepare(`
		INSERT INTO threads (
			id, rollout_path, created_at, updated_at, source, model_provider,
			cwd, title, sandbox_policy, approval_mode, archived, agent_role,
			agent_path, updated_at_ms, thread_source, recency_at_ms, name
		) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
	`);
	const addThread = (row) => insertThread.run(
		row.id,
		row.rolloutPath ?? `/sessions/${row.id}.jsonl`,
		row.createdAt ?? 1,
		row.updatedAt ?? 1,
		row.source ?? "vscode",
		row.modelProvider ?? "openai",
		row.cwd ?? "C:\\Work",
		row.title ?? "fixture title",
		row.sandboxPolicy ?? "workspace-write",
		row.approvalMode ?? "on-request",
		row.archived ?? 0,
		row.agentRole ?? null,
		row.agentPath ?? null,
		row.updatedAtMs ?? row.updatedAt * 1000,
		row.threadSource ?? "user",
		row.recencyAtMs ?? row.updatedAtMs ?? row.updatedAt * 1000,
		row.name ?? row.id
	);

	addThread({
		id: "user-new",
		name: "Newest user thread",
		cwd: "\\\\?\\C:\\Work\\Project",
		updatedAt: 30,
		recencyAtMs: 30000
	});
	addThread({
		id: "user-old",
		name: "Older user thread",
		updatedAt: 10
	});
	addThread({
		id: "archived-user",
		name: "Archived user thread",
		updatedAt: 40,
		archived: 1
	});
	addThread({
		id: "guardian-review",
		name: "Guardian review",
		updatedAt: 50,
		threadSource: "guardian_review"
	});
	addThread({
		id: "subagent",
		name: "Subagent",
		updatedAt: 60,
		source: "{\"subagent\":{\"other\":\"worker\"}}",
		agentRole: "worker",
		agentPath: "/root/worker"
	});
	state.close();

	const history = new DatabaseSync(historyPath);
	history.exec(`
		CREATE TABLE thread_turns (
			thread_id TEXT NOT NULL,
			turn_id TEXT NOT NULL,
			rollout_ordinal INTEGER NOT NULL,
			status TEXT NOT NULL,
			PRIMARY KEY (thread_id, turn_id)
		);
		CREATE TABLE thread_items (
			thread_id TEXT NOT NULL,
			turn_id TEXT NOT NULL,
			item_id TEXT NOT NULL,
			rollout_ordinal INTEGER NOT NULL,
			created_at_ms INTEGER NOT NULL,
			item_json TEXT NOT NULL,
			item_type TEXT NOT NULL,
			PRIMARY KEY (thread_id, turn_id, item_id)
		);
	`);
	const addTurn = history.prepare(`
		INSERT INTO thread_turns (thread_id, turn_id, rollout_ordinal, status)
		VALUES (?, ?, ?, 'completed')
	`);
	const addItem = history.prepare(`
		INSERT INTO thread_items (
			thread_id, turn_id, item_id, rollout_ordinal, created_at_ms, item_json, item_type
		) VALUES (?, ?, ?, ?, ?, ?, ?)
	`);
	addTurn.run("user-new", "turn-old", 1);
	addItem.run(
		"user-new",
		"turn-old",
		"old-user",
		1,
		1000,
		JSON.stringify({
			type: "userMessage",
			id: "old-user",
			content: [{ type: "text", text: "SECRET_OLD_USER" }]
		}),
		"userMessage"
	);
	addItem.run(
		"user-new",
		"turn-old",
		"old-agent",
		2,
		2000,
		JSON.stringify({
			type: "agentMessage",
			id: "old-agent",
			text: "SECRET_OLD_AGENT",
			phase: "final_answer"
		}),
		"agentMessage"
	);
	addItem.run(
		"user-new",
		"turn-old",
		"old-commentary",
		8,
		2500,
		JSON.stringify({
			type: "agentMessage",
			id: "old-commentary",
			text: "SECRET_OLD_COMMENTARY",
			phase: "commentary"
		}),
		"agentMessage"
	);
	addItem.run(
		"user-new",
		"turn-old",
		"old-reasoning",
		9,
		2600,
		JSON.stringify({
			type: "reasoning",
			id: "old-reasoning",
			content: ["SECRET_OLD_REASONING"]
		}),
		"reasoning"
	);
	addItem.run(
		"user-new",
		"turn-old",
		"old-command",
		10,
		2700,
		JSON.stringify({
			type: "commandExecution",
			id: "old-command",
			command: "SECRET_OLD_COMMAND",
			aggregatedOutput: "SECRET_OLD_COMMAND_OUTPUT"
		}),
		"commandExecution"
	);
	addTurn.run("user-new", "turn-new", 3);
	addItem.run(
		"user-new",
		"turn-new",
		"new-user",
		3,
		3000,
		JSON.stringify({
			type: "userMessage",
			id: "new-user",
			content: [{ type: "text", text: "SECRET_NEW_USER" }]
		}),
		"userMessage"
	);
	addItem.run(
		"user-new",
		"turn-new",
		"new-commentary",
		4,
		4000,
		JSON.stringify({
			type: "agentMessage",
			id: "new-commentary",
			text: "SECRET_COMMENTARY",
			phase: "commentary"
		}),
		"agentMessage"
	);
	addItem.run(
		"user-new",
		"turn-new",
		"new-reasoning",
		5,
		5000,
		JSON.stringify({
			type: "reasoning",
			id: "new-reasoning",
			content: ["SECRET_REASONING"]
		}),
		"reasoning"
	);
	addItem.run(
		"user-new",
		"turn-new",
		"new-command",
		6,
		6000,
		JSON.stringify({
			type: "commandExecution",
			id: "new-command",
			command: "SECRET_COMMAND",
			aggregatedOutput: "SECRET_COMMAND_OUTPUT"
		}),
		"commandExecution"
	);
	addItem.run(
		"user-new",
		"turn-new",
		"new-agent",
		7,
		7000,
		JSON.stringify({
			type: "agentMessage",
			id: "new-agent",
			text: "SECRET_NEW_AGENT",
			phase: "final_answer"
		}),
		"agentMessage"
	);
	history.close();

	return {
		root,
		statePath,
		historyPath,
		cleanup: () => rmSync(root, { recursive: true, force: true })
	};
}

test("listRecentThreads keeps only non-archived user threads in recency order", async () => {
	const fixture = createFixture();
	try {
		const { listRecentThreads } = await import(probePath);
		const threads = listRecentThreads({
			statePath: fixture.statePath,
			limit: 10
		});

		assert.deepEqual(threads.map((thread) => thread.id), ["user-new", "user-old"]);
		assert.equal(threads[0].name, "Newest user thread");
		assert.equal(threads[0].cwd, "C:\\Work\\Project");
		assert.equal(threads[1].cwd, "C:\\Work");
	} finally {
		fixture.cleanup();
	}
});

test("createContextPreview selects recent turns and reports only counts and character totals", async () => {
	const fixture = createFixture();
	try {
		const { createContextPreview } = await import(probePath);
		const preview = createContextPreview({
			statePath: fixture.statePath,
			historyPath: fixture.historyPath,
			threadId: "user-new",
			recentTurns: 1
		});

		assert.equal(preview.thread.id, "user-new");
		assert.equal(preview.available.turns, 2);
		assert.equal(preview.available.assistantMessages, 2);
		assert.equal(preview.selected.turns, 1);
		assert.equal(preview.selected.messages, 2);
		assert.equal(preview.selected.byRole.user.messages, 1);
		assert.equal(preview.selected.byRole.user.chars, "SECRET_NEW_USER".length);
		assert.equal(preview.selected.byRole.assistant.messages, 1);
		assert.equal(preview.selected.byRole.assistant.chars, "SECRET_NEW_AGENT".length);
		assert.deepEqual(preview.excluded, {
			reasoning: 1,
			commandExecution: 1
		});
		assert.deepEqual(preview.suppressed, {
			agentMessages: {
				commentary: 1,
				partial_answer: 0
			}
		});
		assert.equal(preview.selected.messagesDetail.length, 2);
		assert.deepEqual(
			preview.selected.messagesDetail.map(({ role, turnId, chars }) => ({ role, turnId, chars })),
			[
				{ role: "user", turnId: "turn-new", chars: "SECRET_NEW_USER".length },
				{ role: "assistant", turnId: "turn-new", chars: "SECRET_NEW_AGENT".length }
			]
		);
		assert.equal(JSON.stringify(preview).includes("SECRET_"), false);
	} finally {
		fixture.cleanup();
	}
});

test("createContextPreview refuses internal or archived threads", async () => {
	const fixture = createFixture();
	try {
		const { createContextPreview } = await import(probePath);
		const common = {
			statePath: fixture.statePath,
			historyPath: fixture.historyPath,
			recentTurns: 1
		};

		assert.throws(
			() => createContextPreview({ ...common, threadId: "guardian-review" }),
			/not a non-archived user Codex session/
		);
		assert.throws(
			() => createContextPreview({ ...common, threadId: "archived-user" }),
			/not a non-archived user Codex session/
		);
	} finally {
		fixture.cleanup();
	}
});

test("loadContextMessages returns eligible recent text for the DeepSeek worker", async () => {
	const fixture = createFixture();
	try {
		const { loadContextMessages } = await import(probePath);
		const messages = loadContextMessages({
			statePath: fixture.statePath,
			historyPath: fixture.historyPath,
			threadId: "user-new",
			recentTurns: 1
		});

		assert.deepEqual(
			messages.map(({ role, text, turnId }) => ({ role, text, turnId })),
			[
				{ role: "user", text: "SECRET_NEW_USER", turnId: "turn-new" },
				{ role: "assistant", text: "SECRET_NEW_AGENT", turnId: "turn-new" }
			]
		);
		assert.equal(messages.some((message) => message.text.includes("COMMENTARY")), false);
		assert.equal(messages.some((message) => message.text.includes("REASONING")), false);
	} finally {
		fixture.cleanup();
	}
});

test("list command supports tab-separated output for AHK without exposing message text", () => {
	const fixture = createFixture();
	try {
		const output = execFileSync(
			process.execPath,
			[probeFilePath, "list", "--limit", "5", "--tsv"],
			{
				env: {
					...process.env,
					CODEX_HOME: fixture.root
				},
				encoding: "utf8"
			}
		);

		const lines = output.trim().split(/\r?\n/);
		assert.equal(lines.length, 2);
		assert.deepEqual(lines[0].split("\t").slice(0, 2), ["user-new", "Newest user thread"]);
		assert.deepEqual(lines[0].split("\t").slice(3), ["C:\\Work\\Project"]);
		assert.equal(output.includes("SECRET_"), false);
	} finally {
		fixture.cleanup();
	}
});

test("inspect command exits cleanly without printing stored message text", () => {
	const fixture = createFixture();
	try {
		const output = execFileSync(
			process.execPath,
			[probeFilePath, "inspect", "user-new", "--recent-turns", "1", "--json"],
			{
				env: {
					...process.env,
					CODEX_HOME: fixture.root
				},
				encoding: "utf8"
			}
		);

		const parsed = JSON.parse(output);
		assert.equal(parsed.selected.messages, 2);
		assert.equal(parsed.selected.byRole.user.chars, "SECRET_NEW_USER".length);
		assert.equal(output.includes("SECRET_"), false);
	} finally {
		fixture.cleanup();
	}
});

test("list command prints recent thread metadata and no fixture body text", () => {
	const fixture = createFixture();
	try {
		const output = execFileSync(
			process.execPath,
			[probeFilePath, "list", "--limit", "5", "--json"],
			{
				env: {
					...process.env,
					CODEX_HOME: fixture.root
				},
				encoding: "utf8"
			}
		);

		const threads = JSON.parse(output);
		assert.deepEqual(threads.map((thread) => thread.id), ["user-new", "user-old"]);
		assert.equal(output.includes("SECRET_"), false);
	} finally {
		fixture.cleanup();
	}
});

test("package documents the minimum Node version required for node:sqlite", () => {
	const packageJson = JSON.parse(
		readFileSync(new URL("./package.json", import.meta.url), "utf8")
	);
	assert.match(packageJson.engines.node, />=22\.5/);
	assert.equal(packageJson.type, "module");
});
