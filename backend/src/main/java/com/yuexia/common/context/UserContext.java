package com.yuexia.common.context;

/**
 * 用户上下文工具类（线程本地存储）
 * <p>
 * 在 JWT 认证过滤器中设置当前用户ID，在业务层获取使用。
 * 生命周期：请求开始 → 设置 → 业务处理 → 请求结束 → 清除。
 */
public class UserContext {

    private static final ThreadLocal<Long> USER_ID = new ThreadLocal<>();

    /**
     * 设置当前用户ID
     */
    public static void setCurrentUserId(Long userId) {
        USER_ID.set(userId);
    }

    /**
     * 获取当前用户ID
     * @return 用户ID，未设置时返回 null
     */
    public static Long getCurrentUserId() {
        return USER_ID.get();
    }

    /**
     * 获取当前用户ID，未设置时抛出异常
     */
    public static Long requireCurrentUserId() {
        Long userId = USER_ID.get();
        if (userId == null) {
            throw new IllegalStateException("当前线程未设置用户ID，请确保请求经过认证过滤器");
        }
        return userId;
    }

    /**
     * 清除当前线程的用户ID（在请求结束时调用，防止内存泄漏）
     */
    public static void clear() {
        USER_ID.remove();
    }
}
