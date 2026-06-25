package com.yuexia.service.llm;

import com.yuexia.config.LlmProperties;
import com.yuexia.dto.llm.AnthropicRequest;
import com.yuexia.dto.llm.AnthropicResponse;
import com.yuexia.dto.llm.LlmMessage;
import com.yuexia.exception.LlmException;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;

import java.util.ArrayList;
import java.util.List;

/**
 * Anthropic/Claude protocol adapter.
 * <p>
 * Endpoint: POST {baseUrl}/v1/messages
 * Auth: x-api-key: {apiKey}, anthropic-version: 2023-06-01
 * <p>
 * Key differences from OpenAI protocol:
 * - "system" is a top-level field, not a message in the messages array
 * - Response uses content[0].text instead of choices[0].message.content
 */
@Slf4j
@Component
public class AnthropicProtocolAdapter implements LlmProtocolAdapter {

    private static final String ANTHROPIC_VERSION = "2023-06-01";

    @Override
    public String chat(LlmProperties config, String model, List<LlmMessage> messages) {
        // Extract system prompt from messages (first message with role "system")
        String systemPrompt = null;
        List<AnthropicRequest.AnthropicMessage> anthropicMessages = new ArrayList<>();

        for (LlmMessage msg : messages) {
            if ("system".equals(msg.getRole())) {
                systemPrompt = msg.getContent();
            } else {
                anthropicMessages.add(
                        AnthropicRequest.AnthropicMessage.builder()
                                .role(msg.getRole())
                                .content(msg.getContent())
                                .build()
                );
            }
        }

        AnthropicRequest request = AnthropicRequest.builder()
                .model(model)
                .maxTokens(300)
                .system(systemPrompt)
                .messages(anthropicMessages)
                .build();

        log.info("Anthropic protocol request: model={}, msgCount={}", model, anthropicMessages.size());

        RestClient restClient = RestClient.builder()
                .baseUrl(config.getBaseUrl())
                .defaultHeader("x-api-key", config.getApiKey())
                .defaultHeader("anthropic-version", ANTHROPIC_VERSION)
                .build();

        try {
            AnthropicResponse response = restClient.post()
                    .uri("/v1/messages")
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
                    .body(AnthropicResponse.class);

            if (response == null || response.getContent() == null || response.getContent().isEmpty()) {
                throw new LlmException(config.getProtocol().name(), 0, "Empty response from LLM");
            }

            String content = response.getContent().get(0).getText();
            int inputTokens = response.getUsage() != null ? response.getUsage().getInputTokens() : -1;
            int outputTokens = response.getUsage() != null ? response.getUsage().getOutputTokens() : -1;

            log.info("Anthropic protocol response: model={}, inputTokens={}, outputTokens={}, contentLen={}",
                    model, inputTokens, outputTokens, content != null ? content.length() : 0);

            return content;

        } catch (LlmException e) {
            throw e;
        } catch (Exception e) {
            throw new LlmException(config.getProtocol().name(),
                    "LLM call error: " + e.getMessage(), e);
        }
    }
}
