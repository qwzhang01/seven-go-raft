package com.yuexia.service.llm;

import com.yuexia.config.LlmProperties;
import com.yuexia.dto.llm.LlmMessage;

import java.util.List;

/**
 * Protocol adapter for LLM API calls.
 * Each protocol (OpenAI, Anthropic, etc.) has its own implementation.
 */
public interface LlmProtocolAdapter {

    /**
     * Call LLM and return the reply text.
     *
     * @param config   LLM configuration (baseUrl, apiKey, etc.)
     * @param model    Model identifier to use
     * @param messages Chat messages including system prompt
     * @return AI reply text
     */
    String chat(LlmProperties config, String model, List<LlmMessage> messages);
}
