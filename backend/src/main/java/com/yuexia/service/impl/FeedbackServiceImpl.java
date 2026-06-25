package com.yuexia.service.impl;

import com.yuexia.dto.CreateFeedbackRequest;
import com.yuexia.entity.Feedback;
import com.yuexia.exception.BusinessException;
import com.yuexia.exception.ErrorCode;
import com.yuexia.mapper.FeedbackMapper;
import com.yuexia.service.FeedbackService;
import com.yuexia.service.SensitiveWordService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

@Slf4j
@Service
@RequiredArgsConstructor
public class FeedbackServiceImpl implements FeedbackService {

    private final FeedbackMapper feedbackMapper;
    private final SensitiveWordService sensitiveWordService;

    @Override
    public Long createFeedback(Long userId, CreateFeedbackRequest request) {
        // 敏感词检测
        if (sensitiveWordService.containsSensitiveWord(request.getContent())) {
            throw new BusinessException(ErrorCode.CONTENT_MODERATION_FAILED, "反馈内容包含敏感词，请修改");
        }

        Feedback feedback = Feedback.builder()
                .userId(userId)
                .category(request.getCategory())
                .content(request.getContent())
                .contact(request.getContact())
                .build();
        feedbackMapper.insert(feedback);

        log.info("Feedback created: userId={}, category={}, feedbackId={}", userId, request.getCategory(), feedback.getId());
        return feedback.getId();
    }
}
