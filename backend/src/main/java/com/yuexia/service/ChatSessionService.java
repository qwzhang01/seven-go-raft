package com.yuexia.service;

import com.yuexia.dto.*;

public interface ChatSessionService {

    /**
     * T4-01: 创建/获取会话
     */
    SessionVO createOrGetSession(Long userId, Long characterId);

    /**
     * T4-02: 会话列表
     */
    SessionListVO getSessionList(Long userId, int page, int pageSize);

    /**
     * T4-03: 会话详情
     */
    SessionDetailVO getSessionDetail(Long userId, Long sessionId);

    /**
     * T4-04: 删除会话
     */
    void deleteSession(Long userId, Long sessionId);
}
