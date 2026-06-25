package com.yuexia.controller;

import com.yuexia.dto.*;
import com.yuexia.service.ChatSessionService;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

/**
 * 聊天会话控制器
 * Phase 4 任务：
 * T4-01: POST /v1/chat/sessions — 创建/获取会话
 * T4-02: GET /v1/chat/sessions — 会话列表
 * T4-03: GET /v1/chat/sessions/:sessionId — 会话详情
 * T4-04: DELETE /v1/chat/sessions/:sessionId — 删除会话
 */
@RestController
@RequestMapping("/v1/chat/sessions")
@RequiredArgsConstructor
public class ChatSessionController {

    private final ChatSessionService chatSessionService;

    // ===== T4-01: 创建/获取会话 =====

    @PostMapping
    public ApiResponse<SessionVO> createOrGetSession(
            @AuthenticationPrincipal Long userId,
            @RequestBody CreateSessionRequest request) {
        SessionVO session = chatSessionService.createOrGetSession(userId, request.getCharacterId());
        return ApiResponse.ok(session);
    }

    // ===== T4-02: 会话列表 =====

    @GetMapping
    public ApiResponse<SessionListVO> getSessions(
            @AuthenticationPrincipal Long userId,
            @RequestParam(defaultValue = "1") int page,
            @RequestParam(defaultValue = "10") int pageSize) {
        SessionListVO result = chatSessionService.getSessionList(userId, page, pageSize);
        return ApiResponse.ok(result);
    }

    // ===== T4-03: 会话详情 =====

    @GetMapping("/{sessionId}")
    public ApiResponse<SessionDetailVO> getSessionDetail(
            @AuthenticationPrincipal Long userId,
            @PathVariable Long sessionId) {
        SessionDetailVO detail = chatSessionService.getSessionDetail(userId, sessionId);
        return ApiResponse.ok(detail);
    }

    // ===== T4-04: 删除会话 =====

    @DeleteMapping("/{sessionId}")
    public ApiResponse<Void> deleteSession(
            @AuthenticationPrincipal Long userId,
            @PathVariable Long sessionId) {
        chatSessionService.deleteSession(userId, sessionId);
        return ApiResponse.ok();
    }
}
