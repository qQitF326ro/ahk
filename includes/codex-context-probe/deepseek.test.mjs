import assert from "node:assert/strict";
import { execFile, execFileSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { createServer } from "node:http";
import { DatabaseSync } from "node:sqlite";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";
import { promisify } from "node:util";

import { callDeepSeek } from "./deepseek.mjs";

const workerPath = fileURLToPath(new URL("./deepseek-worker.mjs", import.meta.url));
const execFileAsync = promisify(execFile);

async function withServer(handler, callback) {
	const server = createServer((req, res) => {
		res.setHeader("connection", "close");
		handler(req, res);
	});
	await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
	const address = server.address();
	try {
		await callback(`http://127.0.0.1:${address.port}`);
	} finally {
		server.closeIdleConnections?.();
		server.closeAllConnections?.();
		await new Promise((resolve) => server.close(() => resolve()));
	}
}

function createWorkerFixture() {
	const root = mkdtempSync(join(tmpdir(), "codex-polisher-worker-"));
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
			archived INTEGER NOT NULL DEFAULT 0,
			agent_role TEXT,
			agent_path TEXT,
			updated_at_ms INTEGER,
			thread_source TEXT,
			recency_at_ms INTEGER NOT NULL DEFAULT 0,
			name TEXT
		);
		INSERT INTO threads (
			id, rollout_path, created_at, updated_at, source, model_provider,
			cwd, title, sandbox_policy, approval_mode, archived, updated_at_ms,
			thread_source, recency_at_ms, name
		) VALUES (
			'user-thread', '/fixture.jsonl', 1, 1, 'vscode', 'deepseek',
			'C:\\Work', 'Fixture', 'workspace-write', 'on-request', 0, 1000,
			'user', 1000, 'Fixture user thread'
		);
	`);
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
		INSERT INTO thread_turns VALUES ('user-thread', 'turn-1', 1, 'completed');
	`);
	const insert = history.prepare(`
		INSERT INTO thread_items VALUES (?, ?, ?, ?, ?, ?, ?)
	`);
	insert.run(
		"user-thread",
		"turn-1",
		"user-1",
		1,
		1000,
		JSON.stringify({
			type: "userMessage",
			id: "user-1",
			content: [{ type: "text", text: "TARGET_WITH_CONTEXT" }]
		}),
		"userMessage"
	);
	insert.run(
		"user-thread",
		"turn-1",
		"assistant-1",
		2,
		2000,
		JSON.stringify({
			type: "agentMessage",
			id: "assistant-1",
			text: "USEFUL_CONTEXT",
			phase: "final_answer"
		}),
		"agentMessage"
	);
	history.close();

	return {
		root,
		cleanup: () => rmSync(root, { recursive: true, force: true })
	};
}

test("callDeepSeek sends an OpenAI-compatible chat request and returns message content", async () => {
	let requestBody;
	let authorization;
	await withServer((req, res) => {
		let body = "";
		req.setEncoding("utf8");
		req.on("data", (chunk) => { body += chunk; });
		req.on("end", () => {
			requestBody = JSON.parse(body);
			authorization = req.headers.authorization;
			res.writeHead(200, { "content-type": "application/json" });
			res.end(JSON.stringify({
				choices: [{ message: { role: "assistant", content: "POLISHED_PROMPT" } }]
			}));
		});
	}, async (baseUrl) => {
		const result = await callDeepSeek({
			apiKey: "test-secret-key",
			baseUrl,
			temperature: 0.4,
			maxTokens: 1024,
			thinkingMode: false,
			messages: [
				{ role: "system", content: "SYSTEM" },
				{ role: "user", content: "USER" }
			]
		});
		assert.equal(result, "POLISHED_PROMPT");
	});

	assert.equal(authorization, "Bearer test-secret-key");
	assert.equal(requestBody.model, "deepseek-flash");
	assert.equal(requestBody.temperature, 0.4);
	assert.equal(requestBody.max_tokens, 1024);
	assert.deepEqual(requestBody.thinking, { type: "disabled" });
	assert.deepEqual(requestBody.messages, [
		{ role: "system", content: "SYSTEM" },
		{ role: "user", content: "USER" }
	]);
	assert.equal(requestBody.stream, false);
});

test("callDeepSeek reports HTTP failures without leaking the API key", async () => {
	await withServer((_req, res) => {
		res.writeHead(401, { "content-type": "application/json" });
		res.end(JSON.stringify({ error: { message: "invalid credentials", type: "auth_error" } }));
	}, async (baseUrl) => {
		await assert.rejects(
			callDeepSeek({
				apiKey: "super-secret-key",
				baseUrl,
				messages: [{ role: "user", content: "x" }]
			}),
			(error) => {
				assert.match(error.message, /DeepSeek API 401/);
				assert.match(error.message, /invalid credentials/);
				assert.equal(error.message.includes("super-secret-key"), false);
				return true;
			}
		);
	});
});

test("callDeepSeek rejects a missing API key before making a request", async () => {
	await assert.rejects(
		callDeepSeek({
			apiKey: "",
			baseUrl: "http://127.0.0.1:1",
			messages: [{ role: "user", content: "x" }]
		}),
		/DEEPSEEK_API_KEY/
	);
});

test("callDeepSeek timeout covers response body reading", async () => {
	await withServer((_req, res) => {
		res.writeHead(200, { "content-type": "application/json" });
		res.write("{");
	}, async (baseUrl) => {
		const timeout = new Promise((_, reject) => {
			setTimeout(() => reject(new Error("test watchdog expired")), 500);
		});
		await assert.rejects(
			Promise.race([
				callDeepSeek({
					apiKey: "test-key",
					baseUrl,
					messages: [{ role: "user", content: "x" }],
					timeoutMs: 50
				}),
				timeout
			]),
			(error) => {
				assert.notEqual(error.message, "test watchdog expired");
				return true;
			}
		);
	});
});

test("latest command writes only the latest user prompt for GUI prefill", () => {
	const fixture = createWorkerFixture();
	try {
		const outputPath = join(fixture.root, "latest.txt");
		execFileSync(process.execPath, [
			workerPath,
			"latest",
			"--thread", "user-thread",
			"--recent-turns", "1",
			"--codex-home", fixture.root,
			"--output", outputPath
		], { encoding: "utf8" });

		assert.equal(readFileSync(outputPath, "utf8"), "TARGET_WITH_CONTEXT");
	} finally {
		fixture.cleanup();
	}
});

test("generate command uses session context and writes the polished result", async () => {
	const fixture = createWorkerFixture();
	try {
		let seenBody;
		const requestPath = join(fixture.root, "request.json");
		const outputPath = join(fixture.root, "result.txt");
		const errorPath = join(fixture.root, "error.txt");
		writeFileSync(requestPath, "\uFEFF" + JSON.stringify({
			threadId: "user-thread",
			recentTurns: 1,
			mode: "user",
			templateId: "user-prompt-professional",
			level: "standard",
			targetPrompt: "TARGET_WITH_CONTEXT",
			maxInputChars: 12000,
			maxOutputTokens: 2048,
			temperature: 0.35,
			thinkingMode: true,
			contextAware: true,
			contextMaxMessages: 8,
			contextMaxChars: 4000,
			timeoutMs: 60000,
			model: "deepseek-flash"
		}), "utf8");

		await withServer((req, res) => {
			let body = "";
			req.setEncoding("utf8");
			req.on("data", (chunk) => { body += chunk; });
			req.on("end", () => {
				seenBody = JSON.parse(body);
				res.writeHead(200, { "content-type": "application/json" });
				res.end(JSON.stringify({
					choices: [{ message: { role: "assistant", content: "DEEPSEEK_RESULT" } }]
				}));
			});
		}, async (baseUrl) => {
			const { stdout } = await execFileAsync(process.execPath, [
				workerPath,
				"generate",
				"--request", requestPath,
				"--output", outputPath,
				"--error-output", errorPath,
				"--codex-home", fixture.root
			], {
				encoding: "utf8",
				env: {
					...process.env,
					DEEPSEEK_API_KEY: "worker-test-key",
					DEEPSEEK_BASE_URL: baseUrl
				}
			});
			assert.equal(stdout.trim(), "");
		});

		assert.equal(readFileSync(outputPath, "utf8"), "DEEPSEEK_RESULT");
		assert.equal(readFileSync(errorPath, "utf8"), "");
		assert.equal(
			seenBody.messages.some((message) =>
				message.role === "assistant" &&
				message.content.includes("USEFUL_CONTEXT")
			),
			true
		);
		assert.equal(seenBody.max_tokens, 2048);
		assert.equal(seenBody.temperature, 0.35);
		assert.deepEqual(seenBody.thinking, { type: "enabled" });
		assert.equal(seenBody.model, "deepseek-flash");
	} finally {
		fixture.cleanup();
	}
});

test("generate command rejects drafts over maxInputChars before calling the API", async () => {
	const fixture = createWorkerFixture();
	try {
		const requestPath = join(fixture.root, "request-too-long.json");
		const outputPath = join(fixture.root, "result-too-long.txt");
		const errorPath = join(fixture.root, "error-too-long.txt");
		writeFileSync(requestPath, JSON.stringify({
			threadId: "user-thread",
			recentTurns: 1,
			mode: "user",
			templateId: "user-prompt-basic",
			level: "light",
			targetPrompt: "x".repeat(250),
			maxInputChars: 200,
			maxOutputTokens: 512,
			temperature: 0.3,
			thinkingMode: false,
			contextAware: false,
			contextMaxMessages: 0,
			contextMaxChars: 0,
			timeoutMs: 60000,
			model: "deepseek-flash"
		}), "utf8");

		await assert.rejects(
			execFileAsync(process.execPath, [
				workerPath,
				"generate",
				"--request", requestPath,
				"--output", outputPath,
				"--error-output", errorPath,
				"--codex-home", fixture.root
			], {
				encoding: "utf8",
				env: {
					...process.env,
					DEEPSEEK_API_KEY: "worker-test-key"
				}
			})
		);
		assert.match(readFileSync(errorPath, "utf8"), /maxInputChars/);
	} finally {
		fixture.cleanup();
	}
});
