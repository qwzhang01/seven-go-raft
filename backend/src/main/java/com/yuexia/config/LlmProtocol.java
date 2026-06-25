package com.yuexia.config;

/**
 * LLM protocol type — determines the API format used to communicate with the provider.
 * Most providers (OpenAI, DeepSeek, Volcano Ark, Alibaba Bailian, Groq, Mistral, etc.)
 * are compatible with the OPENAI protocol; only Anthropic/Claude uses its own protocol.
 */
public enum LlmProtocol {
    OPENAI,
    ANTHROPIC
}
