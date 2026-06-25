package com.yuexia.controller;

import com.yuexia.dto.ApiResponse;
import com.yuexia.dto.RegisterPushTokenRequest;
import com.yuexia.service.PushService;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

/**
 * 推送控制器
 * T9-05: POST /v1/push/tokens — 注册推送 Token
 */
@RestController
@RequestMapping("/v1/push")
@RequiredArgsConstructor
public class PushController {

    private final PushService pushService;

    @PostMapping("/tokens")
    public ApiResponse<Void> registerPushToken(
            @AuthenticationPrincipal Long userId,
            @RequestBody RegisterPushTokenRequest request) {
        pushService.registerPushToken(userId, request);
        return ApiResponse.ok();
    }
}
