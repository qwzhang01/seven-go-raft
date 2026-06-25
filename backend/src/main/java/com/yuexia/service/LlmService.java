package com.yuexia.service;

import com.yuexia.dto.llm.LlmMessage;

import java.util.List;

public interface LlmService {

    /**
     * 调用 LLM 生成回复（多轮上下文版本）
     *
     * @param systemPrompt 角色 System Prompt
     * @param messages     多轮消息列表（已含 system prompt 在首位）
     * @param isPaid       是否使用付费模型
     * @return AI 回复文本
     */
    String chat(String systemPrompt, List<LlmMessage> messages, boolean isPaid);
}
