package com.yuexia.controller;

import com.yuexia.dto.*;
import com.yuexia.service.SettingsService;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

/**
 * 设置控制器
 * Phase 9 任务：
 * T9-01: GET /v1/settings — 获取用户设置
 * T9-02: PUT /v1/settings/notifications — 更新通知设置
 * T9-03: PUT /v1/settings/privacy — 更新隐私设置
 */
@RestController
@RequestMapping("/v1/settings")
public class SettingsController {

    private final SettingsService settingsService;

    public SettingsController(SettingsService settingsService) {
        this.settingsService = settingsService;
    }

    // ===== T9-01: 获取用户设置 =====

    @GetMapping
    public ApiResponse<UserSettingsVO> getSettings(
            @AuthenticationPrincipal Long userId) {
        UserSettingsVO settings = settingsService.getSettings(userId);
        return ApiResponse.ok(settings);
    }

    // ===== T9-02: 更新通知设置 =====

    @PutMapping("/notifications")
    public ApiResponse<NotificationSettingsVO> updateNotificationSettings(
            @AuthenticationPrincipal Long userId,
            @RequestBody UpdateNotificationSettingsRequest request) {
        NotificationSettingsVO result = settingsService.updateNotificationSettings(userId, request);
        return ApiResponse.ok(result);
    }

    // ===== T9-03: 更新隐私设置 =====

    @PutMapping("/privacy")
    public ApiResponse<PrivacySettingsVO> updatePrivacySettings(
            @AuthenticationPrincipal Long userId,
            @RequestBody UpdatePrivacySettingsRequest request) {
        PrivacySettingsVO result = settingsService.updatePrivacySettings(userId, request);
        return ApiResponse.ok(result);
    }
}
