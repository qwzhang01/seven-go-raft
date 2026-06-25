package com.yuexia.controller;

import com.yuexia.dto.ApiResponse;
import com.yuexia.dto.AuthResponse;
import com.yuexia.dto.WechatLoginRequest;
import com.yuexia.dto.PhoneLoginRequest;
import com.yuexia.dto.SendVerifyCodeRequest;
import com.yuexia.dto.RefreshTokenRequest;
import com.yuexia.service.AuthService;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;

/**
 * 认证控制器
 * 微信登录 + 手机号登录 + 验证码 + Token 刷新 + 登出
 */
@Slf4j
@RestController
@RequestMapping("/v1/auth")
@RequiredArgsConstructor
public class AuthController {

    private final AuthService authService;

    /**
     * POST /v1/auth/wechat — 微信一键登录
     */
    @PostMapping("/wechat")
    public ApiResponse<AuthResponse> wechatLogin(@Valid @RequestBody WechatLoginRequest request) {
        AuthResponse resp = authService.wechatLogin(request.getCode());
        return ApiResponse.ok(resp);
    }

    /**
     * POST /v1/auth/phone — 手机号登录/绑定
     */
    @PostMapping("/phone")
    public ApiResponse<AuthResponse> phoneLogin(@Valid @RequestBody PhoneLoginRequest request) {
        AuthResponse resp = authService.phoneLogin(request.getPhone(), request.getVerifyCode());
        return ApiResponse.ok(resp);
    }

    /**
     * POST /v1/auth/verify-code — 发送验证码
     */
    @PostMapping("/verify-code")
    public ApiResponse<Void> sendVerifyCode(@Valid @RequestBody SendVerifyCodeRequest request) {
        authService.sendVerifyCode(request.getPhone());
        return ApiResponse.ok();
    }

    /**
     * POST /v1/auth/refresh — Token 刷新
     */
    @PostMapping("/refresh")
    public ApiResponse<AuthResponse> refreshToken(@Valid @RequestBody RefreshTokenRequest request) {
        AuthResponse resp = authService.refreshToken(request.getRefreshToken());
        return ApiResponse.ok(resp);
    }

    /**
     * POST /v1/auth/logout — 登出
     */
    @PostMapping("/logout")
    public ApiResponse<Void> logout(HttpServletRequest request) {
        // 从 SecurityContext 获取 userId（白名单路径可能导致 auth 为 null）
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || auth.getPrincipal() == null) {
            return ApiResponse.ok();
        }
        Long userId = Long.valueOf(auth.getPrincipal().toString());

        // 从 Authorization Header 提取 Token
        String bearerToken = request.getHeader("Authorization");
        String token = bearerToken != null && bearerToken.startsWith("Bearer ")
                ? bearerToken.substring(7) : null;
        if (token != null) {
            authService.logout(userId, token);
        }
        return ApiResponse.ok();
    }
}