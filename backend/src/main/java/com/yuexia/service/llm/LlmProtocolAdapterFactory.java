package com.yuexia.service.llm;

import com.yuexia.config.LlmProtocol;
import org.springframework.stereotype.Component;

import java.util.EnumMap;
import java.util.List;
import java.util.Map;

/**
 * Factory that maps LlmProtocol enum to the corresponding adapter implementation.
 * Spring auto-injects all LlmProtocolAdapter beans.
 */
@Component
public class LlmProtocolAdapterFactory {

    private final Map<LlmProtocol, LlmProtocolAdapter> adapters;

    public LlmProtocolAdapterFactory(List<LlmProtocolAdapter> adapterList) {
        this.adapters = new EnumMap<>(LlmProtocol.class);
        for (LlmProtocolAdapter adapter : adapterList) {
            if (adapter instanceof OpenAiProtocolAdapter) {
                adapters.put(LlmProtocol.OPENAI, adapter);
            } else if (adapter instanceof AnthropicProtocolAdapter) {
                adapters.put(LlmProtocol.ANTHROPIC, adapter);
            }
        }
    }

    public LlmProtocolAdapter getAdapter(LlmProtocol protocol) {
        LlmProtocolAdapter adapter = adapters.get(protocol);
        if (adapter == null) {
            throw new IllegalArgumentException("Unsupported LLM protocol: " + protocol);
        }
        return adapter;
    }
}
