package com.yuexia.config;

import lombok.Data;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.context.annotation.Configuration;

/**
 * LLM configuration — protocol-driven, not provider-driven.
 * <p>
 * Only 5 fields needed: protocol, baseUrl, apiKey, modelFree, modelPaid.
 * Switching providers (OpenAI, DeepSeek, Volcano Ark, Alibaba Bailian, Groq, etc.)
 * requires zero code changes — just update baseUrl and model in config.
 */
@Data
@Configuration
@ConfigurationProperties(prefix = "app.llm")
public class LlmProperties {

    /** API protocol: openai (covers most providers) or anthropic */
    private LlmProtocol protocol = LlmProtocol.OPENAI;

    /** Base URL of the LLM API endpoint */
    private String baseUrl;

    /** API key for authentication */
    private String apiKey;

    /** Model ID for free-tier users */
    private String modelFree;

    /** Model ID for paid users */
    private String modelPaid;
}
