package com.yuexia.service;

public interface AuthService {
    /**
     * 微信登录：code → 调微信 API 换 openid/unionid → 查/建用户 → 签发 JWT
     */
    com.yuexia.dto.AuthResponse wechatLogin(String code);

    /**
     * 手机号登录：验证码校验 → 查/建用户 → 签发 JWT
     */
    com.yuexia.dto.AuthResponse phoneLogin(String phone, String verifyCode);

    /**
     * 发送验证码：60 秒冷却 + 每日 5 次上限 + 5 分钟有效（Redis 存储）
     */
    void sendVerifyCode(String phone);

    /**
     * Token 刷新：Refresh Token → 新 Access Token + 新 Refresh Token
     */
    com.yuexia.dto.AuthResponse refreshToken(String refreshToken);

    /**
     * 登出：Token 加入 Redis 黑名单（TTL = Token 剩余有效期）
     */
    void logout(Long userId, String token);
}
