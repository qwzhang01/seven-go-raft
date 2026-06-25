package com.yuexia.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.yuexia.dto.*;
import com.yuexia.entity.Order;
import com.yuexia.entity.Subscription;
import com.yuexia.entity.User;
import com.yuexia.entity.UserCharacterRelation;
import com.yuexia.exception.BusinessException;
import com.yuexia.exception.ErrorCode;
import com.yuexia.mapper.OrderMapper;
import com.yuexia.mapper.SubscriptionMapper;
import com.yuexia.mapper.UserCharacterRelationMapper;
import com.yuexia.mapper.UserMapper;
import com.yuexia.service.SubscriptionService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import java.nio.charset.StandardCharsets;
import java.time.LocalDateTime;
import java.time.temporal.ChronoUnit;
import java.util.HexFormat;
import java.util.List;
import java.util.UUID;

@Slf4j
@Service
@RequiredArgsConstructor
public class SubscriptionServiceImpl implements SubscriptionService {

    private final SubscriptionMapper subscriptionMapper;
    private final OrderMapper orderMapper;
    private final UserMapper userMapper;
    private final UserCharacterRelationMapper relationMapper;
    private final StringRedisTemplate redisTemplate;
    private final ObjectMapper objectMapper;

    // 套餐价格（单位：分，1元=100分，所有金额字段统一使用分作为单位）
    private static final int PRICE_MONTHLY = 3900;   // 39元/月
    private static final int PRICE_QUARTERLY = 9900;  // 99元/季（月均33元）
    private static final int PRICE_RELATION = 600;    // 6元/关系

    // 免费配额
    private static final int FREE_DAILY_MESSAGE_LIMIT = 30;
    private static final int FREE_MAX_RELATIONS = 1;

    // Redis key 前缀
    private static final String DAILY_MSG_PREFIX = "daily_msg:";

    // 支付回调签名密钥
    @Value("${app.payment.callback-secret:yuexia-payment-callback-secret}")
    private String callbackSecret;

    // 微信/支付宝配置
    @Value("${app.payment.wechat.appid:}")
    private String wechatPayAppId;

    @Value("${app.payment.wechat.mch-id:}")
    private String wechatMchId;

    @Value("${app.payment.alipay.app-id:}")
    private String alipayAppId;

    // ===== 套餐列表 =====

    @Override
    public List<SubscriptionPlanVO> getPlans() {
        return java.util.List.of(
                SubscriptionPlanVO.builder()
                        .id("monthly")
                        .displayName("月卡")
                        .priceInCents(PRICE_MONTHLY)
                        .priceDisplay("¥" + (PRICE_MONTHLY / 100) + "/月")
                        .monthlyPriceDisplay("¥" + (PRICE_MONTHLY / 100) + "/月")
                        .features(java.util.List.of("无限消息畅聊", "高质量AI模型", "专属角色互动", "深度记忆（3层）"))
                        .isPopular(false)
                        .build(),
                SubscriptionPlanVO.builder()
                        .id("quarterly")
                        .displayName("季卡")
                        .priceInCents(PRICE_QUARTERLY)
                        .priceDisplay("¥" + (PRICE_QUARTERLY / 100) + "/季")
                        .monthlyPriceDisplay("¥" + (PRICE_QUARTERLY / 300) + "/月")
                        .features(java.util.List.of("无限消息畅聊", "高质量AI模型", "专属角色互动", "深度记忆（3层）", "优先体验新角色", "月均省¥6"))
                        .isPopular(true)
                        .build()
        );
    }

    // ===== T8-01: 获取订阅状态 =====

    @Override
    public SubscriptionStatusVO getSubscriptionStatus(Long userId) {
        // 查询有效订阅
        Subscription sub = subscriptionMapper.selectOne(
                new LambdaQueryWrapper<Subscription>()
                        .eq(Subscription::getUserId, userId)
                        .eq(Subscription::getIsDeleted, false)
                        .gt(Subscription::getExpiresAt, LocalDateTime.now())
                        .orderByDesc(Subscription::getCreatedAt)
                        .last("LIMIT 1"));

        if (sub != null) {
            // 付费用户
            int daysRemaining = (int) ChronoUnit.DAYS.between(LocalDateTime.now(), sub.getExpiresAt());
            String planName = "MONTHLY".equals(sub.getPlan()) ? "月度会员"
                    : "QUARTERLY".equals(sub.getPlan()) ? "季度会员" : "关系建立";

            return SubscriptionStatusVO.builder()
                    .isPremium(true)
                    .tier("premium")
                    .planName(planName)
                    .startedAt(sub.getStartedAt() != null ? sub.getStartedAt().toString() : null)
                    .expiresAt(sub.getExpiresAt() != null ? sub.getExpiresAt().toString() : null)
                    .autoRenew(sub.getAutoRenew())
                    .daysRemaining(daysRemaining)
                    .features(SubscriptionFeaturesVO.builder()
                            .unlimitedMessages(true)
                            .highQualityModel(true)
                            .unlimitedRelations(true)
                            .deepMemory(true)
                            .priorityResponse(true)
                            .build())
                    .build();
        }

        // 免费用户 — 从 Redis 获取今日已用消息数
        String today = java.time.LocalDate.now().toString();
        String dailyMsgKey = DAILY_MSG_PREFIX + userId + ":" + today;
        String dailyUsedStr = redisTemplate.opsForValue().get(dailyMsgKey);
        int dailyMessageUsed = dailyUsedStr != null ? Integer.parseInt(dailyUsedStr) : 0;

        // 如果 Redis 中没有，fallback 到 User 表的 todayMessageCount
        if (dailyMessageUsed == 0) {
            User user = userMapper.selectById(userId);
            if (user != null && user.getTodayMessageCount() != null) {
                dailyMessageUsed = user.getTodayMessageCount();
            }
        }

        return SubscriptionStatusVO.builder()
                .isPremium(false)
                .tier("free")
                .quota(SubscriptionQuotaVO.builder()
                        .dailyMessageLimit(FREE_DAILY_MESSAGE_LIMIT)
                        .dailyMessageUsed(dailyMessageUsed)
                        .maxFreeRelations(FREE_MAX_RELATIONS)
                        .build())
                .build();
    }

    // ===== T8-02: 创建订阅订单 =====

    @Override
    @Transactional
    public OrderVO createOrder(Long userId, CreateOrderRequest request) {
        String planType = request.getPlanType();
        int amount;
        String planName;

        switch (planType) {
            case "monthly":
                amount = PRICE_MONTHLY;
                planName = "MONTHLY";
                break;
            case "quarterly":
                amount = PRICE_QUARTERLY;
                planName = "QUARTERLY";
                break;
            case "relation":
                amount = PRICE_RELATION;
                planName = "ESTABLISH_RELATION";
                break;
            default:
                throw new BusinessException(ErrorCode.PARAM_VALIDATION_FAILED, "无效的套餐类型");
        }

        // 检查是否已有有效订阅（monthly/quarterly 互斥）
        if (!"relation".equals(planType)) {
            Long activeCount = subscriptionMapper.selectCount(
                    new LambdaQueryWrapper<Subscription>()
                            .eq(Subscription::getUserId, userId)
                            .eq(Subscription::getIsDeleted, false)
                            .gt(Subscription::getExpiresAt, LocalDateTime.now())
                            .in(Subscription::getPlan, "MONTHLY", "QUARTERLY"));
            if (activeCount > 0) {
                throw new BusinessException(ErrorCode.SUBSCRIPTION_ALREADY_EXISTS, "已有有效订阅");
            }
        }

        // 生成订单号
        String orderId = "ORD" + System.currentTimeMillis() + UUID.randomUUID().toString().substring(0, 6).toUpperCase();

        // 创建订单
        Order order = Order.builder()
                .userId(userId)
                .orderId(orderId)
                .planType(planType)
                .amount(amount)
                .status("PENDING")
                .characterId(request.getCharacterId())
                .createdAt(LocalDateTime.now())
                .expiredAt(LocalDateTime.now().plusMinutes(15)) // 15分钟过期
                .build();
        orderMapper.insert(order);

        log.info("Order created: userId={}, orderId={}, planType={}, amount={}", userId, orderId, planType, amount);

        // 调用微信/支付宝预下单接口获取 paymentParams
        String paymentParams = createPrepayOrder(order);

        // 更新订单的 paymentParams
        order.setPaymentParams(paymentParams);
        orderMapper.updateById(order);

        return OrderVO.builder()
                .id(order.getId())
                .orderId(orderId)
                .planType(planType)
                .amount(amount)
                .status("PENDING")
                .paymentParams(paymentParams)
                .createdAt(order.getCreatedAt().toString())
                .expiredAt(order.getExpiredAt().toString())
                .build();
    }

    // ===== T8-03: 支付回调 =====

    @Override
    @Transactional
    public void handlePaymentCallback(String payload) {
        log.info("Payment callback received: payload length={}", payload != null ? payload.length() : 0);

        if (payload == null || payload.isBlank()) {
            log.warn("Payment callback payload is empty");
            return;
        }

        try {
            JsonNode payloadNode = objectMapper.readTree(payload);

            // 1. 验证回调签名
            String signature = payloadNode.has("signature") ? payloadNode.get("signature").asText() : null;
            String data = payloadNode.has("data") ? payloadNode.get("data").asText() : payload;

            if (!verifyCallbackSignature(data, signature)) {
                log.warn("Payment callback signature verification failed");
                throw new BusinessException(ErrorCode.THIRD_PARTY_ERROR, "回调签名验证失败");
            }

            // 2. 解析 payload 获取 orderId, transactionId
            JsonNode dataNode = payloadNode.has("data") ? objectMapper.readTree(data) : payloadNode;
            String orderId = dataNode.has("orderId") ? dataNode.get("orderId").asText() : null;
            String transactionId = dataNode.has("transactionId") ? dataNode.get("transactionId").asText() : null;
            String status = dataNode.has("status") ? dataNode.get("status").asText() : "PAID";

            if (orderId == null) {
                log.warn("Payment callback missing orderId");
                return;
            }

            // 3. 根据 orderId 查询订单
            Order order = orderMapper.selectOne(
                    new LambdaQueryWrapper<Order>()
                            .eq(Order::getOrderId, orderId)
                            .last("LIMIT 1"));

            if (order == null) {
                log.warn("Payment callback: order not found, orderId={}", orderId);
                return;
            }

            if ("PAID".equals(order.getStatus())) {
                log.info("Payment callback: order already paid, orderId={}", orderId);
                return;
            }

            // 4. 更新订单状态为 PAID
            order.setStatus("PAID");
            order.setTransactionId(transactionId);
            order.setPaidAt(LocalDateTime.now());
            orderMapper.updateById(order);

            // 5. 创建/更新订阅记录
            String planType = order.getPlanType();
            int amount = order.getAmount();

            if ("monthly".equals(planType) || "quarterly".equals(planType)) {
                // 月卡/季卡：设置到期时间
                String plan = "monthly".equals(planType) ? "MONTHLY" : "QUARTERLY";
                int durationDays = "monthly".equals(planType) ? 30 : 90;

                Subscription subscription = Subscription.builder()
                        .userId(order.getUserId())
                        .plan(plan)
                        .amount(amount)
                        .startedAt(LocalDateTime.now())
                        .expiresAt(LocalDateTime.now().plusDays(durationDays))
                        .autoRenew(false)
                        .orderId(orderId)
                        .isDeleted(false)
                        .build();
                subscriptionMapper.insert(subscription);

                // 更新用户订阅类型
                User user = userMapper.selectById(order.getUserId());
                if (user != null) {
                    user.setSubscriptionType(plan);
                    user.setSubscriptionExpiresAt(LocalDateTime.now().plusDays(durationDays));
                    userMapper.updateById(user);
                }

                log.info("Subscription activated: userId={}, plan={}, orderId={}", order.getUserId(), plan, orderId);

            } else if ("relation".equals(planType)) {
                // 关系建立费用已支付：标记关系为已付费
                if (order.getCharacterId() != null) {
                    UserCharacterRelation relation = relationMapper.selectOne(
                            new LambdaQueryWrapper<UserCharacterRelation>()
                                    .eq(UserCharacterRelation::getUserId, order.getUserId())
                                    .eq(UserCharacterRelation::getCharacterId, order.getCharacterId())
                                    .ne(UserCharacterRelation::getStatus, "CANCELLED"));
                    if (relation != null) {
                        // 关系已建立，标记费用已支付（通过 subscription 记录）
                        Subscription relationSub = Subscription.builder()
                                .userId(order.getUserId())
                                .plan("ESTABLISH_RELATION")
                                .amount(amount)
                                .startedAt(LocalDateTime.now())
                                .expiresAt(LocalDateTime.now().plusDays(365)) // 关系费用永久有效
                                .orderId(orderId)
                                .isDeleted(false)
                                .build();
                        subscriptionMapper.insert(relationSub);
                        log.info("Relation payment confirmed: userId={}, characterId={}, orderId={}",
                                order.getUserId(), order.getCharacterId(), orderId);
                    }
                }
            }

        } catch (BusinessException e) {
            throw e;
        } catch (Exception e) {
            log.error("Payment callback processing failed", e);
            throw new BusinessException(ErrorCode.THIRD_PARTY_ERROR, "支付回调处理失败");
        }
    }

    // ===== T8-04: 取消订阅 =====

    @Override
    @Transactional
    public void cancelSubscription(Long userId) {
        Subscription sub = subscriptionMapper.selectOne(
                new LambdaQueryWrapper<Subscription>()
                        .eq(Subscription::getUserId, userId)
                        .eq(Subscription::getIsDeleted, false)
                        .gt(Subscription::getExpiresAt, LocalDateTime.now())
                        .in(Subscription::getPlan, "MONTHLY", "QUARTERLY"));

        if (sub == null) {
            throw new BusinessException(ErrorCode.PARAM_VALIDATION_FAILED, "无有效订阅");
        }

        // 取消自动续费
        sub.setAutoRenew(false);
        subscriptionMapper.updateById(sub);

        log.info("Subscription cancelled (auto-renew disabled): userId={}", userId);
    }

    // ===== 辅助方法 =====

    /**
     * 调用微信/支付宝预下单接口
     * MVP 阶段：生成模拟支付参数（包含签名后的订单信息）
     * 生产环境：替换为实际微信/支付宝 SDK 调用
     */
    private String createPrepayOrder(Order order) {
        try {
            // 构造支付参数 JSON
            // 生产环境应调用微信 JSAPI 支付或支付宝手机网站支付
            var params = new com.fasterxml.jackson.databind.node.ObjectNode(objectMapper.getNodeFactory());
            params.put("orderId", order.getOrderId());
            params.put("amount", order.getAmount());
            params.put("planType", order.getPlanType());
            params.put("expireTime", order.getExpiredAt().toString());

            // 微信支付参数（MVP 模拟）
            if (wechatPayAppId != null && !wechatPayAppId.isBlank()) {
                var wechatParams = new com.fasterxml.jackson.databind.node.ObjectNode(objectMapper.getNodeFactory());
                wechatParams.put("appId", wechatPayAppId);
                wechatParams.put("mchId", wechatMchId);
                wechatParams.put("prepayId", "wx_" + order.getOrderId());
                wechatParams.put("signType", "HMAC-SHA256");
                wechatParams.put("paySign", generateSignature(order.getOrderId(), callbackSecret));
                params.set("wechat", wechatParams);
            }

            // 支付宝参数（MVP 模拟）
            if (alipayAppId != null && !alipayAppId.isBlank()) {
                var alipayParams = new com.fasterxml.jackson.databind.node.ObjectNode(objectMapper.getNodeFactory());
                alipayParams.put("appId", alipayAppId);
                alipayParams.put("tradeNo", "ali_" + order.getOrderId());
                alipayParams.put("signType", "RSA2");
                params.set("alipay", alipayParams);
            }

            // 如果没有配置支付渠道，返回基础参数
            params.put("timestamp", String.valueOf(System.currentTimeMillis()));

            String paymentParams = objectMapper.writeValueAsString(params);
            log.info("Prepay order created: orderId={}, paramsLength={}", order.getOrderId(), paymentParams.length());
            return paymentParams;

        } catch (Exception e) {
            log.error("Failed to create prepay order: orderId={}", order.getOrderId(), e);
            throw new BusinessException(ErrorCode.ORDER_CREATE_FAILED, "预下单失败");
        }
    }

    /**
     * 验证回调签名
     * 使用 HMAC-SHA256 算法验证 data + secret 生成的签名
     */
    private boolean verifyCallbackSignature(String data, String signature) {
        if (signature == null || signature.isBlank()) {
            log.error("Payment callback: signature required but missing");
            return false;
        }
        String expectedSig = generateSignature(data, callbackSecret);
        return expectedSig.equals(signature);
    }

    /**
     * 生成 HMAC-SHA256 签名
     */
    private String generateSignature(String data, String secret) {
        try {
            Mac mac = Mac.getInstance("HmacSHA256");
            SecretKeySpec secretKeySpec = new SecretKeySpec(secret.getBytes(StandardCharsets.UTF_8), "HmacSHA256");
            mac.init(secretKeySpec);
            byte[] hash = mac.doFinal(data.getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(hash);
        } catch (Exception e) {
            log.error("Failed to generate signature", e);
            return "";
        }
    }
}
