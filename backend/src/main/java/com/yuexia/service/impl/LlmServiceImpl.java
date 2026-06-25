package com.yuexia.service.impl;

import com.yuexia.config.LlmProperties;
import com.yuexia.dto.llm.LlmMessage;
import com.yuexia.service.LlmService;
import com.yuexia.service.llm.LlmProtocolAdapter;
import com.yuexia.service.llm.LlmProtocolAdapterFactory;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.List;

@Slf4j
@Service
@RequiredArgsConstructor
public class LlmServiceImpl implements LlmService {

    private final LlmProperties properties;
    private final LlmProtocolAdapterFactory adapterFactory;

    @Override
    public String chat(String systemPrompt, List<LlmMessage> messages, boolean isPaid) {
        String model = isPaid ? properties.getModelPaid() : properties.getModelFree();

        List<LlmMessage> allMessages = new ArrayList<>();
        allMessages.add(LlmMessage.system(systemPrompt));
        allMessages.addAll(messages);

        LlmProtocolAdapter adapter = adapterFactory.getAdapter(properties.getProtocol());
        String result = adapter.chat(properties, model, allMessages);

        log.info("LLM call completed: protocol={}, model={}, isPaid={}, resultLen={}",
                properties.getProtocol(), model, isPaid, result != null ? result.length() : 0);

        return result;
    }
}
