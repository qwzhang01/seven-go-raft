package com.yuexia.controller;

import com.yuexia.dto.*;
import com.yuexia.service.ChatMessageService;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

/**
 * 聊天消息控制器
 * Phase 5 任务：
 * T5-01: POST /v1/chat/sessions/:sessionId/messages — 发送消息
 * T5-02: GET /v1/chat/sessions/:sessionId/messages — 消息历史
 * T5-03: POST /v1/chat/sessions/:sessionId/messages/:messageId/regenerate — 重新生成回复
 * T5-04: POST /v1/chat/sessions/:sessionId/messages/:messageId/report — 举报消息
 */
@RestController
@RequestMapping("/v1/chat/sessions")
@RequiredArgsConstructor
public class ChatMessageController {

    private final ChatMessageService chatMessageService;

    // ===== T5-01: 发送消息 =====

    @PostMapping("/{sessionId}/messages")
    public ApiResponse<SendMessageResponseVO> sendMessage(
            @AuthenticationPrincipal Long userId,
            @PathVariable Long sessionId,
            @RequestBody SendMessageRequest request) {
        SendMessageResponseVO response = chatMessageService.sendMessage(userId, sessionId, request);
        return ApiResponse.ok(response);
    }

    // ===== T5-02: 消息历史 =====

    @GetMapping("/{sessionId}/messages")
    public ApiResponse<MessageHistoryVO> getMessageHistory(
            @AuthenticationPrincipal Long userId,
            @PathVariable Long sessionId,
            @RequestParam(required = false) Long before,
            @RequestParam(defaultValue = "20") int limit) {
        MessageHistoryVO history = chatMessageService.getMessageHistory(userId, sessionId, before, limit);
        return ApiResponse.ok(history);
    }

    // ===== T5-03: 重新生成回复 =====

    @PostMapping("/{sessionId}/messages/{messageId}/regenerate")
    public ApiResponse<SendMessageResponseVO> regenerateMessage(
            @AuthenticationPrincipal Long userId,
            @PathVariable Long sessionId,
            @PathVariable Long messageId) {
        SendMessageResponseVO response = chatMessageService.regenerateMessage(userId, sessionId, messageId);
        return ApiResponse.ok(response);
    }

    // ===== T5-04: 举报消息 =====

    @PostMapping("/{sessionId}/messages/{messageId}/report")
    public ApiResponse<ReportMessageVO> reportMessage(
            @AuthenticationPrincipal Long userId,
            @PathVariable Long sessionId,
            @PathVariable Long messageId,
            @RequestBody ReportMessageRequest request) {
        ReportMessageVO result = chatMessageService.reportMessage(userId, sessionId, messageId, request);
        return ApiResponse.ok(result);
    }
}
