import assert from "node:assert/strict";
import test from "node:test";

import {
	LEVELS,
	buildPolishMessages,
	loadPromptCatalog,
	selectLatestUserMessage
} from "./polisher.mjs";

const contextMessages = [
	{ id: "u1", role: "user", turnId: "t1", text: "CONTEXT_USER_ONE" },
	{ id: "a1", role: "assistant", turnId: "t1", text: "CONTEXT_ASSISTANT_ONE" },
	{ id: "u2", role: "user", turnId: "t2", text: "TARGET_PROMPT" }
];

test("prompt catalog mirrors the repository template families and defaults", () => {
	const catalog = loadPromptCatalog();
	assert.deepEqual(catalog.modes.map((mode) => mode.id), ["system", "user", "iterate"]);
	assert.deepEqual(catalog.defaults, {
		system: "general-optimize",
		user: "user-prompt-professional",
		iterate: "iterate"
	});
	assert.deepEqual(
		catalog.modes.find((mode) => mode.id === "system").templates.map(({ id }) => id),
		["general-optimize", "analytical-optimize", "soul-hermes-compose", "soul-openclaw-compose"]
	);
	assert.deepEqual(
		catalog.modes.find((mode) => mode.id === "user").templates.map(({ id }) => id),
		["user-prompt-basic", "user-prompt-professional", "user-prompt-planning"]
	);
	assert.deepEqual(
		catalog.modes.find((mode) => mode.id === "iterate").templates.map(({ id }) => id),
		["iterate", "soul-iterate"]
	);
	assert.equal(LEVELS.map((level) => level.id).join(","), "light,standard,deep");
});

test("user prompt messages render the selected template and include useful session context", () => {
	const messages = buildPolishMessages({
		mode: "user",
		templateId: "user-prompt-professional",
		level: "standard",
		targetPrompt: "TARGET_PROMPT",
		contextMessages,
		contextAware: true,
		contextMaxMessages: 8,
		maxContextChars: 2000
	});

	assert.equal(messages[0].role, "system");
	assert.match(messages[0].content, /用户提示词精准描述专家/);
	assert.deepEqual(messages.map((message) => message.role), [
		"system",
		"user",
		"assistant",
		"user"
	]);
	assert.equal(messages[1].content, "CONTEXT_USER_ONE");
	assert.equal(messages[2].content, "CONTEXT_ASSISTANT_ONE");
	assert.equal(messages[0].content.includes("CONTEXT_USER_ONE"), false);
	assert.match(messages[0].content, /指代/);
	assert.match(messages[0].content, /省略/);
	assert.equal(
		messages.map((message) => message.content).join("\n").match(/TARGET_PROMPT/g).length,
		1
	);
	assert.equal(messages.some((message) => message.content.includes("{{#helpers")), false);
	assert.equal(messages.some((message) => message.content.includes("{{/helpers")), false);
});

test("context can be disabled and respects the message-count window", () => {
	const disabled = buildPolishMessages({
		mode: "user",
		templateId: "user-prompt-professional",
		level: "standard",
		targetPrompt: "TARGET_PROMPT",
		contextMessages,
		contextAware: false,
		contextMaxMessages: 8,
		maxContextChars: 4000
	});
	assert.deepEqual(disabled.map((message) => message.role), ["system", "user"]);
	assert.equal(disabled.some((message) => message.content.includes("CONTEXT_USER_ONE")), false);

	const limited = buildPolishMessages({
		mode: "user",
		templateId: "user-prompt-professional",
		level: "standard",
		targetPrompt: "TARGET_PROMPT",
		contextMessages,
		contextAware: true,
		contextMaxMessages: 1,
		maxContextChars: 4000
	});
	assert.deepEqual(limited.map((message) => message.role), ["system", "assistant", "user"]);
	assert.equal(limited[1].content, "CONTEXT_ASSISTANT_ONE");
});

test("optimization level changes the explicit rewrite intensity", () => {
	const build = (level) => buildPolishMessages({
		mode: "system",
		templateId: "general-optimize",
		level,
		targetPrompt: "写给团队看的周报",
		contextMessages: []
	}).map((message) => message.content).join("\n");

	const light = build("light");
	const deep = build("deep");
	assert.match(light, /轻量/);
	assert.match(light, /尽量保留/);
	assert.match(deep, /深度/);
	assert.match(deep, /完整重构/);
	assert.notEqual(light, deep);
});

test("iteration mode renders previous prompt and feedback without Mustache helper markers", () => {
	const messages = buildPolishMessages({
		mode: "iterate",
		templateId: "iterate",
		level: "standard",
		previousPrompt: "PREVIOUS_PROMPT",
		iterateInput: "请再简洁一些",
		contextMessages
	});
	const combined = messages.map((message) => message.content).join("\n");

	assert.match(combined, /提示词迭代优化专家/);
	assert.match(combined, /PREVIOUS_PROMPT/);
	assert.match(combined, /请再简洁一些/);
	assert.doesNotMatch(combined, /\{\{#helpers/);
	assert.doesNotMatch(combined, /\{\{\{lastOptimizedPrompt\}\}\}/);
});

test("template family mismatches are rejected", () => {
	assert.throws(() => buildPolishMessages({
		mode: "user",
		templateId: "iterate",
		level: "standard",
		targetPrompt: "target",
		contextMessages: []
	}), /does not belong to mode user/);
});

test("the latest eligible user message can populate the target editor", () => {
	assert.equal(selectLatestUserMessage(contextMessages), "TARGET_PROMPT");
	assert.equal(selectLatestUserMessage([
		{ role: "assistant", text: "only assistant" }
	]), null);
});
