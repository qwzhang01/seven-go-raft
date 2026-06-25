package com.yuexia.service;

import com.yuexia.dto.CreateFeedbackRequest;

public interface FeedbackService {

    /**
     * T9-04: 提交反馈
     */
    Long createFeedback(Long userId, CreateFeedbackRequest request);
}
