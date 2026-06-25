package com.yuexia.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

/**
 * Wechat login request
 */
@Data
public class WechatLoginRequest {

    @NotBlank(message = "微信授权code不能为空")
    private String code;
}
