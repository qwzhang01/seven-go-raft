package com.yuexia.service.llm;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.yuexia.config.LlmProperties;
import com.yuexia.dto.llm.LlmMessage;
import com.yuexia.dto.llm.LlmRequest;
import com.yuexia.dto.llm.LlmResponse;
import com.yuexia.exception.LlmException;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;

import java.util.List;

/**
 * OpenAI-compatible protocol adapter.
 * Covers: OpenAI, DeepSeek, Volcano Ark, Alibaba Bailian, Groq, Mistral, Together AI, etc.
 * <p>
 * Endpoint: POST {baseUrl}/chat/completions
 * Auth: Authorization: Bearer {apiKey}
 */
@Slf4j
@Component
public class OpenAiProtocolAdapter implements LlmProtocolAdapter {

    private final ObjectMapper objectMapper;

    public OpenAiProtocolAdapter(ObjectMapper objectMapper) {
        this.objectMapper = objectMapper;
    }

    @Override
    public String chat(LlmProperties config, String model, List<LlmMessage> messages) {
        LlmRequest request = LlmRequest.builder()
                .model(model)
                .messages(messages)
                .temperature(0.85)
                .maxTokens(300)
                .build();

        log.info("OpenAI protocol request: model={}, msgCount={}", model, messages.size());

        RestClient restClient = RestClient.builder()
                .baseUrl(config.getBaseUrl())
                .defaultHeader("Authorization", "Bearer " + config.getApiKey())
                .build();

        try {
            LlmResponse response = restClient.post()
                    .uri("/chat/completions")
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(request)
                    .retrieve()
                    .onStatus(
                            status -> status.isError(),
                            (req, res) -> {
                                String body = new String(res.getBody().readAllBytes());
                                throw new LlmException(config.getProtocol().name(),
                                        res.getStatusCode().value(), body);
                            }
                    )
                    .body(LlmResponse.class);

            if (response == null || response.getChoices() == null || response.getChoices().isEmpty()) {
                throw new LlmException(config.getProtocol().name(), 0, "Empty response from LLM");
            }

            String content = response.getChoices().get(0).getMessage().getContent();
            int tokens = response.getUsage() != null
                    ? response.getUsage().getTotalTokens()
                    : 0;

            log.info("OpenAI protocol response: model={}, tokens={}, contentLen={}",
                    model, tokens, content != null ? content.length() : 0);

            return content;

        } catch (LlmException e) {
            throw e;
        } catch (Exception e) {
            throw new LlmException(config.getProtocol().name(),
                    "LLM call error: " + e.getMessage(), e);
        }
    }
}
