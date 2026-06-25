package com.yuexia.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 注册推送 Token 请求 DTO
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
@JsonInclude(JsonInclude.Include.NON_NULL)
public class RegisterPushTokenRequest {

    /** 推送 Token */
    private String token;

    /** 平台：apns / fcm */
    private String platform;

    /** 设备 ID */
    private String deviceId;
}
