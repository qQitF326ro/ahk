const DEFAULT_BASE_URL = "https://api.deepseek.com";
const DEFAULT_MODEL = "deepseek-flash";
const DEFAULT_TIMEOUT_MS = 120000;

function buildEndpoint(baseUrl) {
	const normalized = String(baseUrl || DEFAULT_BASE_URL).replace(/\/+$/, "");
	if (normalized.endsWith("/chat/completions")) return normalized;
	return `${normalized}/chat/completions`;
}

async function readErrorDetail(response) {
	const text = await response.text();
	if (text === "") return response.statusText || "Unknown API error";
	try {
		const payload = JSON.parse(text);
		const message = payload?.error?.message;
		if (typeof message === "string" && message.trim() !== "") return message.trim();
	} catch {
		// Fall through to a bounded plain-text excerpt.
	}
	return text.slice(0, 1000);
}

async function callDeepSeek({
	apiKey,
	messages,
	baseUrl = process.env.DEEPSEEK_BASE_URL || DEFAULT_BASE_URL,
	model = process.env.DEEPSEEK_MODEL || DEFAULT_MODEL,
	temperature,
	maxTokens,
	thinkingMode,
	timeoutMs = DEFAULT_TIMEOUT_MS,
	fetchImpl = fetch
}) {
	if (typeof apiKey !== "string" || apiKey.trim() === "") {
		throw new Error("DEEPSEEK_API_KEY is not set");
	}
	if (!Array.isArray(messages) || messages.length === 0) {
		throw new Error("messages must be a non-empty array");
	}

	const controller = new AbortController();
	const timeout = setTimeout(() => controller.abort(), timeoutMs);
	try {
		const body = {
			model,
			messages,
			stream: false
		};
		if (Number.isFinite(temperature)) body.temperature = temperature;
		if (Number.isInteger(maxTokens)) body.max_tokens = maxTokens;
		if (typeof thinkingMode === "boolean") {
			body.thinking = { type: thinkingMode ? "enabled" : "disabled" };
		}
		const response = await fetchImpl(buildEndpoint(baseUrl), {
			method: "POST",
			headers: {
				"content-type": "application/json",
				authorization: `Bearer ${apiKey.trim()}`
			},
			body: JSON.stringify(body),
			signal: controller.signal
		});

		if (!response.ok) {
			const detail = await readErrorDetail(response);
			throw new Error(`DeepSeek API ${response.status}: ${detail}`);
		}

		let payload;
		try {
			payload = await response.json();
		} catch (error) {
			if (controller.signal.aborted) throw error;
			throw new Error("DeepSeek API returned invalid JSON");
		}
		const content = payload?.choices?.[0]?.message?.content;
		if (typeof content !== "string" || content.trim() === "") {
			throw new Error("DeepSeek API returned no assistant content");
		}
		return content.trim();
	} catch (error) {
		if (controller.signal.aborted) throw new Error("DeepSeek request timed out");
		throw error;
	} finally {
		clearTimeout(timeout);
	}
}

export {
	DEFAULT_BASE_URL,
	DEFAULT_MODEL,
	buildEndpoint,
	callDeepSeek
};
