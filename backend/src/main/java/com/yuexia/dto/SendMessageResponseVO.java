package com.yuexia.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 发送消息响应 VO
 * 对齐 api-design.md 8.1 出参
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class SendMessageResponseVO {

    /** 用户消息 */
    private MessageVO userMessage;

    /** AI 回复消息（可能有多条：动作描述 + 对话内容） */
    private MessageVO assistantMessage;

    /** AI 第二段回复（动作描述，如「她缓缓放下咖啡杯，微微侧过头看你一眼」） */
    private MessageVO assistantMessage2;

    /** 剩余配额 */
    private Integer quotaRemaining;
}
