package com.yuexia.service;

import com.yuexia.entity.ChatMessage;
import com.yuexia.entity.ChatSession;

import java.util.List;

public interface ChatService {

    /**
     * 发送消息，返回 AI 回复（含多段拆分，返回主回复消息）
     */
    ChatMessage sendMessage(Long userId, Long characterId, String content);

    /**
     * 重新生成回复：根据已有历史消息上下文重新调用 LLM，不创建新用户消息
     *
     * @param userId      用户 ID
     * @param sessionId   会话 ID
     * @param characterId 角色 ID
     * @return AI 回复消息
     */
    ChatMessage regenerateReply(Long userId, Long sessionId, Long characterId);

    /**
     * 用户的聊天会话列表
     */
    List<ChatSession> getSessions(Long userId);

    /**
     * 会话历史消息（分页）
     */
    List<ChatMessage> getMessages(Long sessionId, int page, int size);
}
