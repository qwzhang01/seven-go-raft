package com.yuexia.controller;

import com.yuexia.dto.ApiResponse;
import com.yuexia.dto.CreateFeedbackRequest;
import com.yuexia.service.FeedbackService;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

/**
 * 反馈控制器
 * T9-04: POST /v1/feedback — 提交反馈
 */
@RestController
@RequestMapping("/v1/feedback")
@RequiredArgsConstructor
public class FeedbackController {

    private final FeedbackService feedbackService;

    @PostMapping
    public ApiResponse<Map<String, Long>> createFeedback(
            @AuthenticationPrincipal Long userId,
            @RequestBody CreateFeedbackRequest request) {
        Long feedbackId = feedbackService.createFeedback(userId, request);
        return ApiResponse.ok(Map.of("feedbackId", feedbackId));
    }
}
