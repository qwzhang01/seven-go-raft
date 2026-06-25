package com.yuexia.service.impl;

import com.yuexia.service.SmsService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

/**
 * 短信发送服务实现
 * <p>
 * MVP 阶段：仅日志记录。配置 sms.provider=tencent/aliyun 后可切换为真实发送。
 */
@Slf4j
@Service
public class SmsServiceImpl implements SmsService {

    @Value("${sms.provider:none}")
    private String provider;

    @Value("${sms.signName:月下}")
    private String signName;

    @Value("${sms.templateId:}")
    private String templateId;

    @Override
    public void sendVerifyCode(String phone, String code) {
        if ("none".equalsIgnoreCase(provider)) {
            // MVP：仅日志，不实际发送
            log.info("[SMS-MOCK] 验证码发送: phone={}, code={}, sign={}, template={}",
                    phone, code, signName, templateId);
            return;
        }

        // TODO: 接入真实短信服务商（腾讯云 / 阿里云）
        // 根据 provider 分发到对应 SDK
        log.warn("[SMS] 短信服务商 {} 尚未接入，验证码: phone={}, code={}", provider, phone, code);
    }
}
