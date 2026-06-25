package com.yuexia.service;

import com.yuexia.dto.*;

public interface ChatMessageService {

    /**
     * T5-01: 发送消息
     */
    SendMessageResponseVO sendMessage(Long userId, Long sessionId, SendMessageRequest request);

    /**
     * T5-02: 消息历史（游标分页）
     */
    MessageHistoryVO getMessageHistory(Long userId, Long sessionId, Long before, int limit);

    /**
     * T5-03: 重新生成回复
     */
    SendMessageResponseVO regenerateMessage(Long userId, Long sessionId, Long messageId);

    /**
     * T5-04: 举报消息
     */
    ReportMessageVO reportMessage(Long userId, Long sessionId, Long messageId, ReportMessageRequest request);
}
