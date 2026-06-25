package com.yuexia.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import com.yuexia.exception.ErrorCode;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

/**
 * 统一响应封装类
 * code=0 表示成功，非0 表示业务错误码
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class ApiResponse<T> {

    private int code;
    private String message;
    private T data;

    // ===== 静态工厂方法 =====

    /** 成功（含数据） */
    public static <T> ApiResponse<T> ok(T data) {
        return new ApiResponse<>(0, "success", data);
    }

    /** 成功（无数据） */
    public static <T> ApiResponse<T> ok() {
        return new ApiResponse<>(0, "success", null);
    }

    /** 业务错误（错误码 + 消息） */
    public static <T> ApiResponse<T> error(int code, String message) {
        return new ApiResponse<>(code, message, null);
    }

    /** 业务错误（通过 ErrorCode 枚举） */
    public static <T> ApiResponse<T> error(ErrorCode errorCode) {
        return new ApiResponse<>(errorCode.getCode(), errorCode.getMessage(), null);
    }

    /** 业务错误（通过 ErrorCode 枚举 + 自定义详情） */
    public static <T> ApiResponse<T> error(ErrorCode errorCode, String detail) {
        String message = detail != null ? errorCode.getMessage() + ": " + detail : errorCode.getMessage();
        return new ApiResponse<>(errorCode.getCode(), message, null);
    }

    /**
     * 分页结果封装
     */
    @Data
    @NoArgsConstructor
    @AllArgsConstructor
    @JsonInclude(JsonInclude.Include.NON_NULL)
    public static class PageResult<T> {
        private List<T> items;
        private long total;
        private int page;
        private int pageSize;
        private boolean hasMore;

        public static <T> PageResult<T> of(List<T> items, long total, int page, int pageSize) {
            boolean hasMore = (long) page * pageSize < total;
            return new PageResult<>(items, total, page, pageSize, hasMore);
        }
    }
}
