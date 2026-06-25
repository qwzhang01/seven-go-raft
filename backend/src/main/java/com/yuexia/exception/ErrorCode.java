package com.yuexia.exception;

import lombok.Getter;

/**
 * 业务错误码枚举
 * 对齐 api-design.md 附录 A
 */
@Getter
public enum ErrorCode {

    SUCCESS(0, 200, "success"),
    CONTENT_MODERATION_FAILED(40001, 400, "内容安全审核不通过"),
    PARAM_VALIDATION_FAILED(40002, 400, "请求参数校验失败"),
    TOKEN_INVALID(40101, 401, "Token 无效或已过期"),
    VERIFY_CODE_INVALID(40102, 400, "验证码错误或已过期"),
    PHONE_ALREADY_BOUND(40103, 400, "手机号已绑定其他账号"),
    CHAT_ROUNDS_INSUFFICIENT(40301, 403, "聊天轮数不足"),
    FREE_RELATION_LIMIT(40302, 403, "免费用户关系上限"),
    RELATION_ALREADY_EXISTS(40303, 403, "已建立关系"),
    MEMORY_ACCESS_DENIED(40304, 403, "未建立关系无权访问记忆"),
    ACCESS_DENIED(40305, 403, "无权访问"),
    SUBSCRIPTION_ALREADY_EXISTS(40401, 409, "已有有效订阅"),
    ORDER_CREATE_FAILED(40402, 500, "订单创建失败"),
    MESSAGE_QUOTA_EXCEEDED(42901, 429, "今日消息上限"),
    VERIFY_CODE_RATE_LIMIT(42902, 429, "验证码发送过于频繁"),
    USER_NOT_FOUND(40403, 404, "用户不存在"),
    CHARACTER_NOT_FOUND(40404, 404, "角色不存在"),
    SESSION_NOT_FOUND(40405, 404, "会话不存在"),
    FREE_MESSAGE_LIMIT_REACHED(42903, 429, "今日免费消息已达上限"),
    LLM_CALL_FAILED(50001, 500, "AI 模型调用失败"),
    THIRD_PARTY_ERROR(50002, 500, "第三方服务异常"),
    INTERNAL_ERROR(50003, 500, "系统内部错误"),
    ;

    private final int code;
    private final int httpStatus;
    private final String message;

    ErrorCode(int code, int httpStatus, String message) {
        this.code = code;
        this.httpStatus = httpStatus;
        this.message = message;
    }
}
