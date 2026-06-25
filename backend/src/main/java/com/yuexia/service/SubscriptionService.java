package com.yuexia.service;

import com.yuexia.dto.*;

import java.util.List;

public interface SubscriptionService {

    /**
     * 获取可用套餐列表
     */
    List<SubscriptionPlanVO> getPlans();

    /**
     * T8-01: 获取订阅状态
     */
    SubscriptionStatusVO getSubscriptionStatus(Long userId);

    /**
     * T8-02: 创建订阅订单
     */
    OrderVO createOrder(Long userId, CreateOrderRequest request);

    /**
     * T8-03: 支付回调
     */
    void handlePaymentCallback(String payload);

    /**
     * T8-04: 取消订阅
     */
    void cancelSubscription(Long userId);
}
