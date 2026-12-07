#!/usr/bin/env node

import { readFileSync, writeFileSync } from "node:fs";
import { resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { callDeepSeek } from "./deepseek.mjs";
import { buildPolishMessages, selectLatestUserMessage } from "./polisher.mjs";
import {
	databasePaths,
	loadContextMessages,
	resolveCodexHome
} from "./probe.mjs";

function parseArgs(argv) {
	const options = { positionals: [] };
	for (let index = 0; index < argv.length; index += 1) {
		const arg = argv[index];
		if (arg.startsWith("--")) {
			const key = arg.slice(2);
			const value = argv[index + 1];
			if (value === undefined || value.startsWith("--")) throw new Error(`Missing value for --${key}`);
			options[key] = value;
			index += 1;
		} else {
			options.positionals.push(arg);
		}
	}
	return options;
}

function requireOption(options, key) {
	const value = options[key];
	if (typeof value !== "string" || value.trim() === "") throw new Error(`--${key} is required`);
	return value;
}

function loadCodexContext(options, threadId) {
	const codexHome = resolveCodexHome(options["codex-home"]);
	const paths = databasePaths(codexHome);
	return loadContextMessages({
		statePath: paths.statePath,
		historyPath: paths.historyPath,
		threadId,
		recentTurns: options["recent-turns"] ?? 6
	});
}

async function runLatest(options) {
	const threadId = requireOption(options, "thread");
	const outputPath = resolve(requireOption(options, "output"));
	const messages = loadCodexContext(options, threadId);
	const latest = selectLatestUserMessage(messages);
	if (latest === null) throw new Error("No eligible user message found in the selected thread");
	writeFileSync(outputPath, latest, "utf8");
}

async function runGenerate(options) {
	const requestPath = resolve(requireOption(options, "request"));
	const outputPath = resolve(requireOption(options, "output"));
	const requestText = readFileSync(requestPath, "utf8").replace(/^\uFEFF/, "");
	const request = JSON.parse(requestText);
	if (typeof request.threadId !== "string" || request.threadId.trim() === "") {
		throw new Error("request.threadId is required");
	}

	const maxInputChars = Number(request.maxInputChars ?? 12000);
	const inputText = request.mode === "iterate"
		? `${request.previousPrompt ?? ""}\n${request.iterateInput ?? ""}`
		: String(request.targetPrompt ?? "");
	const inputChars = [...inputText].length;
	if (!Number.isInteger(maxInputChars) || maxInputChars < 200 || maxInputChars > 200000) {
		throw new Error("request.maxInputChars must be an integer between 200 and 200000");
	}
	if (inputChars > maxInputChars) {
		throw new Error(`Input exceeds maxInputChars (${inputChars}/${maxInputChars})`);
	}

	const contextAware = request.contextAware !== false;
	const contextMaxMessages = Number(request.contextMaxMessages ?? 8);
	const contextMessages = contextAware
		? loadCodexContext({
			...options,
			"recent-turns": contextMaxMessages ||
				request.recentTurns ||
				options["recent-turns"] ||
				6
		}, request.threadId)
		: [];
	const messages = buildPolishMessages({
		mode: request.mode,
		templateId: request.templateId,
		level: request.level,
		targetPrompt: request.targetPrompt,
		previousPrompt: request.previousPrompt,
		iterateInput: request.iterateInput,
		contextMessages,
		contextAware,
		contextMaxMessages,
		contextMaxChars: Number(request.contextMaxChars ?? 4000)
	});
	const result = await callDeepSeek({
		apiKey: process.env.DEEPSEEK_API_KEY,
		messages,
		baseUrl: request.baseUrl,
		model: request.model,
		temperature: Number(request.temperature ?? 0.3),
		maxTokens: Number(request.maxOutputTokens ?? 8192),
		thinkingMode: request.thinkingMode !== false,
		timeoutMs: Number(request.timeoutMs ?? 60000)
	});
	writeFileSync(outputPath, result, "utf8");
}

async function main(argv) {
	const options = parseArgs(argv);
	const command = options.positionals[0];
	const errorOutputPath = options["error-output"] ? resolve(options["error-output"]) : null;

	try {
		if (command === "latest") {
			await runLatest(options);
		} else if (command === "generate") {
			await runGenerate(options);
		} else {
			throw new Error(`Unknown command: ${command ?? "(missing)"}`);
		}
		if (errorOutputPath) writeFileSync(errorOutputPath, "", "utf8");
	} catch (error) {
		const message = error instanceof Error ? error.message : String(error);
		if (errorOutputPath) writeFileSync(errorOutputPath, message, "utf8");
		else console.error(`deepseek-worker: ${message}`);
		process.exitCode = 1;
	}
}

if (process.argv[1] && resolve(process.argv[1]) === resolve(fileURLToPath(import.meta.url))) {
	await main(process.argv.slice(2));
}

export {
	loadCodexContext,
	main,
	parseArgs,
	runGenerate,
	runLatest
};
