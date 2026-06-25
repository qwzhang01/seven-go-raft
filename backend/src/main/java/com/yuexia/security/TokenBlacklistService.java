package com.yuexia.security;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Service;

import java.util.concurrent.TimeUnit;

/**
 * Token 黑名单服务（Redis）
 * - blacklist(token, ttlSeconds) → 将 Token 加入 Redis 黑名单
 * - isBlacklisted(token) → 检查 Token 是否在黑名单
 * - TTL = Token 剩余有效期
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class TokenBlacklistService {

    private static final String PREFIX = "token:blacklist:";

    private final StringRedisTemplate redisTemplate;
    private final JwtUtil jwtUtil;

    /**
     * 将 Token 加入黑名单
     * @param token JWT Token
     * @param ttlSeconds 过期时间（秒），通常 = Token 剩余有效期
     */
    public void blacklist(String token, long ttlSeconds) {
        if (ttlSeconds <= 0) {
            ttlSeconds = 1; // 至少 1 秒
        }
        redisTemplate.opsForValue().set(PREFIX + token, "1", ttlSeconds, TimeUnit.SECONDS);
        log.info("Token blacklisted, TTL={}s", ttlSeconds);
    }

    /**
     * 检查 Token 是否在黑名单中
     */
    public boolean isBlacklisted(String token) {
        return Boolean.TRUE.equals(redisTemplate.hasKey(PREFIX + token));
    }

    /**
     * 登出时加入黑名单（自动计算 TTL）
     */
    public void blacklistOnLogout(String token) {
        if (jwtUtil.isTokenExpired(token)) {
            // 已过期的 Token 无需加入黑名单
            return;
        }
        // 计算剩余有效期
        long ttlSeconds = jwtUtil.getRemainingExpirationSeconds(token);
        blacklist(token, ttlSeconds);
    }
}
