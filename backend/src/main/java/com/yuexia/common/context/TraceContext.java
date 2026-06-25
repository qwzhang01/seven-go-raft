package com.yuexia.common.context;

import org.slf4j.MDC;

/**
 * 链路追踪上下文（MDC 工具类）
 * <p>
 * 在请求入口处设置 traceId，在 JWT 认证后设置 userId，
 * 所有通过 SLF4J 输出的日志自动携带这两个字段，便于链路追踪和问题排查。
 * <p>
 * 生命周期：请求开始 → 设置 → 业务处理 → 请求结束 → 清除。
 */
public class TraceContext {

    /** MDC key for trace ID */
    public static final String TRACE_ID_KEY = "traceId";
    /** MDC key for user ID */
    public static final String USER_ID_KEY = "userId";
    /** HTTP Header name for passing traceId across services */
    public static final String TRACE_ID_HEADER = "X-Trace-Id";

    private TraceContext() {}

    /**
     * 设置 traceId 到 MDC
     */
    public static void setTraceId(String traceId) {
        if (traceId != null) {
            MDC.put(TRACE_ID_KEY, traceId);
        }
    }

    /**
     * 获取当前 MDC 中的 traceId
     */
    public static String getTraceId() {
        return MDC.get(TRACE_ID_KEY);
    }

    /**
     * 设置 userId 到 MDC
     */
    public static void setUserId(Long userId) {
        if (userId != null) {
            MDC.put(USER_ID_KEY, String.valueOf(userId));
        }
    }

    /**
     * 获取当前 MDC 中的 userId
     */
    public static String getUserId() {
        return MDC.get(USER_ID_KEY);
    }

    /**
     * 清除当前线程的 MDC（在请求结束时调用，防止内存泄漏）
     */
    public static void clear() {
        MDC.remove(TRACE_ID_KEY);
        MDC.remove(USER_ID_KEY);
    }
}