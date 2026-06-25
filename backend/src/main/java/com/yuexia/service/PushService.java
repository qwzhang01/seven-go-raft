package com.yuexia.service;

import com.yuexia.dto.RegisterPushTokenRequest;

public interface PushService {

    /**
     * T9-05: 注册推送 Token
     */
    void registerPushToken(Long userId, RegisterPushTokenRequest request);
}
