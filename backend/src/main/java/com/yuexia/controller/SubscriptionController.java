package com.yuexia.controller;

import com.yuexia.dto.*;
import com.yuexia.service.SubscriptionService;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

/**
 * 订阅控制器
 * Phase 8 任务：
 * T8-01: GET /v1/subscriptions/status — 获取订阅状态
 * T8-02: POST /v1/subscriptions/orders — 创建订阅订单
 * T8-03: POST /v1/subscriptions/callback — 支付回调
 * T8-04: DELETE /v1/subscriptions — 取消订阅
 */
@RestController
@RequestMapping("/v1/subscriptions")
@RequiredArgsConstructor
public class SubscriptionController {

    private final SubscriptionService subscriptionService;

    // ===== 获取可用套餐列表 =====

    @GetMapping("/plans")
    public ApiResponse<java.util.List<SubscriptionPlanVO>> getPlans() {
        return ApiResponse.ok(subscriptionService.getPlans());
    }

    // ===== T8-01: 获取订阅状态 =====

    @GetMapping("/status")
    public ApiResponse<SubscriptionStatusVO> getSubscriptionStatus(
            @AuthenticationPrincipal Long userId) {
        SubscriptionStatusVO status = subscriptionService.getSubscriptionStatus(userId);
        return ApiResponse.ok(status);
    }

    // ===== T8-02: 创建订阅订单 =====

    @PostMapping("/orders")
    public ApiResponse<OrderVO> createOrder(
            @AuthenticationPrincipal Long userId,
            @RequestBody CreateOrderRequest request) {
        OrderVO order = subscriptionService.createOrder(userId, request);
        return ApiResponse.ok(order);
    }

    // ===== T8-03: 支付回调（无需认证）=====

    @PostMapping("/callback")
    public String paymentCallback(@RequestBody String payload) {
        subscriptionService.handlePaymentCallback(payload);
        return "success";
    }

    // ===== T8-04: 取消订阅 =====

    @DeleteMapping
    public ApiResponse<Void> cancelSubscription(
            @AuthenticationPrincipal Long userId) {
        subscriptionService.cancelSubscription(userId);
        return ApiResponse.ok();
    }
}
