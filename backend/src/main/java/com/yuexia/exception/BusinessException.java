package com.yuexia.exception;

import lombok.Getter;

/**
 * 自定义业务异常
 * 携带 ErrorCode + 可选的 detail 详情
 */
@Getter
public class BusinessException extends RuntimeException {

    private final ErrorCode errorCode;
    private final String detail;
    private final int httpStatus;

    public BusinessException(ErrorCode errorCode) {
        super(errorCode.getMessage());
        this.errorCode = errorCode;
        this.detail = null;
        this.httpStatus = errorCode.getHttpStatus();
    }

    public BusinessException(ErrorCode errorCode, String detail) {
        super(detail != null ? errorCode.getMessage() + ": " + detail : errorCode.getMessage());
        this.errorCode = errorCode;
        this.detail = detail;
        this.httpStatus = errorCode.getHttpStatus();
    }

    /** 便捷构造：直接用错误码 code + message（用于未定义枚举的场景，默认 HTTP 400） */
    public BusinessException(int code, String message) {
        super(message);
        this.errorCode = null;
        this.detail = null;
        // 尝试匹配已有的枚举以获取正确的 httpStatus，否则默认 400
        int httpStatusCode = 400;
        for (ErrorCode ec : ErrorCode.values()) {
            if (ec.getCode() == code) {
                httpStatusCode = ec.getHttpStatus();
                break;
            }
        }
        this.httpStatus = httpStatusCode;
    }
}
