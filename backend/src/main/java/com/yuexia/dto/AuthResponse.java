package com.yuexia.dto;

import lombok.*;

/**
 * 认证响应 DTO
 * 含 Access Token 和 Refresh Token
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class AuthResponse {
    private String accessToken;
    private String refreshToken;
    private Long userId;
    private String nickname;
    private String avatarUrl;
    private Boolean hasPassword;
    private String subscriptionType;
}
