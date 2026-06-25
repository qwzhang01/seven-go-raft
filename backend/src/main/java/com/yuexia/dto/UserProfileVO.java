package com.yuexia.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 用户个人资料 VO
 * 对齐 api-design.md 5.1 出参
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class UserProfileVO {

    // ===== 基础信息 =====
    private Long id;
    private String nickname;
    private String avatarUrl;
    private String gender;
    private String birthday;
    private String bio;

    // ===== 联系方式（脱敏）=====
    private String phone;

    // ===== 账号状态 =====
    private Boolean hasPassword;
    private Boolean wechatBound;

    // ===== 订阅信息 =====
    private String subscriptionTier;
    private String subscriptionExpiresAt;

    // ===== 关系统计 =====
    private Integer relationCount;

    // ===== 消息配额 =====
    private MessageQuota messageQuota;

    @Data
    @Builder
    @NoArgsConstructor
    @AllArgsConstructor
    @JsonInclude(JsonInclude.Include.NON_NULL)
    public static class MessageQuota {
        private Integer dailyLimit;
        private Integer dailyUsed;
        private Boolean unlimited;
    }
}
