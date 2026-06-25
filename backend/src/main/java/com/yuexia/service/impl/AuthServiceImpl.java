package com.yuexia.service.impl;

import com.yuexia.dto.AuthResponse;
import com.yuexia.entity.User;
import com.yuexia.exception.BusinessException;
import com.yuexia.exception.ErrorCode;
import com.yuexia.mapper.UserMapper;
import com.yuexia.security.JwtUtil;
import com.yuexia.security.TokenBlacklistService;
import com.yuexia.service.AuthService;
import com.yuexia.service.SmsService;
import lombok.Data;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestTemplate;

import java.time.LocalDateTime;
import java.util.Random;
import java.util.concurrent.TimeUnit;

/**
 * 认证服务实现
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class AuthServiceImpl implements AuthService {

    private final UserMapper userMapper;
    private final JwtUtil jwtUtil;
    private final PasswordEncoder passwordEncoder;
    private final TokenBlacklistService tokenBlacklistService;
    private final StringRedisTemplate redisTemplate;
    private final RestTemplate restTemplate;
    private final SmsService smsService;

    // ===== 微信登录相关配置 =====
    @Value("${wechat.appid:}")
    private String wechatAppId;

    @Value("${wechat.secret:}")
    private String wechatSecret;

    @Value("${spring.profiles.active:prod}")
    private String activeProfile;

    // ===== 验证码配置 =====
    private static final String VERIFY_CODE_PREFIX = "verify_code:";
    private static final String VERIFY_CODE_RATE_PREFIX = "verify_code_rate:";
    private static final long VERIFY_CODE_TTL_SECONDS = 300; // 5 分钟
    private static final long VERIFY_CODE_COOLDOWN_SECONDS = 60; // 60 秒冷却
    private static final int VERIFY_CODE_DAILY_LIMIT = 5; // 每日 5 次上限

    /**
     * 微信登录：code → 调微信 API 换 openid/unionid → 查/建用户 → 签发 JWT
     * 开发环境（dev）下跳过微信 API 调用，直接签发 ID=1 测试用户的 JWT
     */
    @Override
    public AuthResponse wechatLogin(String code) {
        // ===== 开发环境：跳过微信 API 调用，直接签发测试用户 JWT =====
        if ("dev".equals(activeProfile)) {
            log.info("[DEV MODE] Skipping WeChat API, signing JWT for test user (id=1)");
            User testUser = userMapper.selectById(1L);
            if (testUser == null) {
                throw new BusinessException(ErrorCode.USER_NOT_FOUND, "开发环境测试用户(id=1)不存在，请先初始化数据库");
            }

            String accessToken = jwtUtil.generateToken(testUser.getId());
            String refreshToken = jwtUtil.generateRefreshToken(testUser.getId());

            return AuthResponse.builder()
                    .accessToken(accessToken)
                    .refreshToken(refreshToken)
                    .userId(testUser.getId())
                    .nickname(testUser.getNickname())
                    .avatarUrl(testUser.getAvatarUrl())
                    .hasPassword(testUser.getHasPassword())
                    .subscriptionType(testUser.getSubscriptionType())
                    .build();
        }

        // 1. 调用微信 API 换取 openid/unionid
        String url = String.format(
                "https://api.weixin.qq.com/sns/jscode2session?appid=%s&secret=%s&js_code=%s&grant_type=authorization_code",
                wechatAppId, wechatSecret, code
        );
        WechatSessionResponse wechatResp = restTemplate.getForObject(url, WechatSessionResponse.class);
        if (wechatResp == null || wechatResp.getOpenid() == null) {
            throw new BusinessException(ErrorCode.TOKEN_INVALID, "微信登录失败，请重试");
        }

        String openid = wechatResp.getOpenid();
        String unionid = wechatResp.getUnionid();

        // 2. 查找或创建用户
        User user = userMapper.findByOpenid(openid);
        if (user == null) {
            user = User.builder()
                    .openid(openid)
                    .unionid(unionid)
                    .nickname("月下用户" + (1000 + new Random().nextInt(9000)))                    .hasPassword(false)
                    .wechatBound(true)
                    .subscriptionType("FREE")
                    .todayMessageCount(0)
                    .createdAt(LocalDateTime.now())
                    .updatedAt(LocalDateTime.now())
                    .build();
            userMapper.insert(user);
            log.info("New user created via WeChat: userId={}, openid={}", user.getId(), openid);
        }

        // 3. 签发 JWT
        String accessToken = jwtUtil.generateToken(user.getId());
        String refreshToken = jwtUtil.generateRefreshToken(user.getId());

        return AuthResponse.builder()
                .accessToken(accessToken)
                .refreshToken(refreshToken)
                .userId(user.getId())
                .nickname(user.getNickname())
                .avatarUrl(user.getAvatarUrl())
                .hasPassword(user.getHasPassword())
                .subscriptionType(user.getSubscriptionType())
                .build();
    }

    /**
     * 手机号登录：验证码校验 → 查/建用户 → 签发 JWT
     */
    @Override
    public AuthResponse phoneLogin(String phone, String verifyCode) {
        // 1. 验证码校验
        String storedCode = redisTemplate.opsForValue().get(VERIFY_CODE_PREFIX + phone);
        if (storedCode == null || !storedCode.equals(verifyCode)) {
            throw new BusinessException(ErrorCode.VERIFY_CODE_INVALID, "验证码错误或已过期");
        }
        // 验证通过后删除
        redisTemplate.delete(VERIFY_CODE_PREFIX + phone);

        // 2. 查找或创建用户
        User user = userMapper.findByPhone(phone);
        if (user == null) {
            user = User.builder()
                    .phone(phone)
                    .nickname("月下用户" + (1000 + new Random().nextInt(9000)))
                    .hasPassword(false)
                    .wechatBound(false)
                    .subscriptionType("FREE")
                    .todayMessageCount(0)
                    .createdAt(LocalDateTime.now())
                    .updatedAt(LocalDateTime.now())
                    .build();
            userMapper.insert(user);
            log.info("New user created via phone: userId={}, phone={}", user.getId(), phone);
        }

        // 3. 签发 JWT
        String accessToken = jwtUtil.generateToken(user.getId());
        String refreshToken = jwtUtil.generateRefreshToken(user.getId());

        return AuthResponse.builder()
                .accessToken(accessToken)
                .refreshToken(refreshToken)
                .userId(user.getId())
                .nickname(user.getNickname())
                .avatarUrl(user.getAvatarUrl())
                .hasPassword(user.getHasPassword())
                .subscriptionType(user.getSubscriptionType())
                .build();
    }

    /**
     * 发送验证码：60 秒冷却 + 每日 5 次上限 + 5 分钟有效（Redis 存储）
     */
    @Override
    public void sendVerifyCode(String phone) {
        // 1. 检查 60 秒冷却
        String cooldownKey = VERIFY_CODE_RATE_PREFIX + phone;
        if (Boolean.TRUE.equals(redisTemplate.hasKey(cooldownKey))) {
            throw new BusinessException(ErrorCode.VERIFY_CODE_RATE_LIMIT, "验证码发送过于频繁，请60秒后重试");
        }

        // 2. 检查每日 5 次上限
        String dailyCountKey = VERIFY_CODE_RATE_PREFIX + "daily:" + phone;
        String dailyCountStr = redisTemplate.opsForValue().get(dailyCountKey);
        int dailyCount = dailyCountStr == null ? 0 : Integer.parseInt(dailyCountStr);
        if (dailyCount >= VERIFY_CODE_DAILY_LIMIT) {
            throw new BusinessException(ErrorCode.VERIFY_CODE_RATE_LIMIT, "今日验证码发送次数已达上限");
        }

        // 3. 生成 6 位验证码
        String code = String.valueOf(100000 + new Random().nextInt(900000));

        // 4. 存入 Redis（5 分钟有效）
        redisTemplate.opsForValue().set(VERIFY_CODE_PREFIX + phone, code, VERIFY_CODE_TTL_SECONDS, TimeUnit.SECONDS);

        // 5. 设置冷却（60 秒）
        redisTemplate.opsForValue().set(cooldownKey, "1", VERIFY_CODE_COOLDOWN_SECONDS, TimeUnit.SECONDS);

        // 6. 更新每日计数
        if (dailyCountStr == null) {
            // 当天第一次，设置到午夜过期
            long secondsUntilMidnight = java.time.Duration.between(
                    LocalDateTime.now(),
                    LocalDateTime.now().plusDays(1).withHour(0).withMinute(0).withSecond(0)
            ).getSeconds();
            redisTemplate.opsForValue().set(dailyCountKey, "1", secondsUntilMidnight, TimeUnit.SECONDS);
        } else {
            redisTemplate.opsForValue().increment(dailyCountKey);
        }

        log.info("Verify code generated for phone={}", phone);

        // 通过 SmsService 发送验证码（MVP 阶段日志输出，配置真实 provider 后自动切换）
        smsService.sendVerifyCode(phone, code);
    }

    /**
     * Token 刷新：Refresh Token → 新 Access Token + 新 Refresh Token
     */
    @Override
    public AuthResponse refreshToken(String refreshToken) {
        // 1. 验证 Refresh Token
        if (!jwtUtil.validateToken(refreshToken) || !jwtUtil.isRefreshToken(refreshToken)) {
            throw new BusinessException(ErrorCode.TOKEN_INVALID, "Refresh Token 无效或已过期");
        }

        // 2. 检查是否在黑名单
        if (tokenBlacklistService.isBlacklisted(refreshToken)) {
            throw new BusinessException(ErrorCode.TOKEN_INVALID, "Refresh Token 已失效");
        }

        // 3. 提取 userId 并签发新 Token
        Long userId = jwtUtil.getUserIdFromToken(refreshToken);
        User user = userMapper.selectById(userId);
        if (user == null) {
            throw new BusinessException(ErrorCode.TOKEN_INVALID, "用户不存在");
        }

        // 4. 将旧 Refresh Token 加入黑名单
        long remaining = jwtUtil.getRemainingExpirationSeconds(refreshToken);
        tokenBlacklistService.blacklist(refreshToken, remaining);

        // 5. 签发新 Token
        String newAccessToken = jwtUtil.generateToken(userId);
        String newRefreshToken = jwtUtil.generateRefreshToken(userId);

        return AuthResponse.builder()
                .accessToken(newAccessToken)
                .refreshToken(newRefreshToken)
                .userId(user.getId())
                .nickname(user.getNickname())
                .avatarUrl(user.getAvatarUrl())
                .hasPassword(user.getHasPassword())
                .subscriptionType(user.getSubscriptionType())
                .build();
    }

    /**
     * 登出：Token 加入 Redis 黑名单（TTL = Token 剩余有效期）
     */
    @Override
    public void logout(Long userId, String token) {
        tokenBlacklistService.blacklistOnLogout(token);
        log.info("User logged out: userId={}", userId);
    }

    // ===== 内部类 =====

    @Data
    private static class WechatSessionResponse {
        private String openid;
        private String unionid;
    }
}
