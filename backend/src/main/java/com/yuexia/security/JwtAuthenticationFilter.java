package com.yuexia.security;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.yuexia.common.context.TraceContext;
import com.yuexia.common.context.UserContext;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import lombok.extern.slf4j.Slf4j;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.web.authentication.WebAuthenticationDetailsSource;
import org.springframework.core.Ordered;
import org.springframework.stereotype.Component;
import org.springframework.util.AntPathMatcher;
import org.springframework.util.StringUtils;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.util.Set;

/**
 * JWT 认证过滤器
 * - 从 Authorization: Bearer <token> 提取 JWT
 * - 验证 Token → 设置 SecurityContext 认证信息
 * - Token 无效/过期 → 返回 40101 错误
 * - 白名单路径跳过认证
 * - 实现 Ordered 接口以支持 Spring Security 的 addFilterBefore/addFilterAfter
 */
@Slf4j
@Component
public class JwtAuthenticationFilter extends OncePerRequestFilter implements Ordered {

    private final JwtUtil jwtUtil;
    private final AntPathMatcher pathMatcher = new AntPathMatcher();
    private final ObjectMapper objectMapper = new ObjectMapper();

    /** 白名单：无需认证的路径 */
    private static final Set<String> WHITELIST_PATHS = Set.of(
            "/v1/auth/**",
            "/v1/subscriptions/callback"
    );

    public JwtAuthenticationFilter(JwtUtil jwtUtil) {
        this.jwtUtil = jwtUtil;
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request,
                                    HttpServletResponse response,
                                    FilterChain filterChain) throws ServletException, IOException {
        // 白名单路径跳过认证
        // 使用 getServletPath() 而非 getRequestURI()，因为 getRequestURI() 包含 context-path（如 /api），
        // 而白名单模式（如 /v1/auth/**）是基于 servlet 路径定义的，不含 context-path
        String requestPath = request.getServletPath();
        if (isWhitelisted(requestPath)) {
            filterChain.doFilter(request, response);
            return;
        }

        // 从 Authorization Header 提取 Token
        String token = extractToken(request);
        if (token == null) {
            sendUnauthorized(response, 40101, "缺少认证 Token");
            return;
        }

        // 验证 Token
        if (!jwtUtil.validateToken(token)) {
            sendUnauthorized(response, 40101, "Token 无效或已过期");
            return;
        }

        // 从 Token 提取 userId 并设置认证信息
        try {
            Long userId = jwtUtil.getUserIdFromToken(token);
            UsernamePasswordAuthenticationToken authentication =
                    new UsernamePasswordAuthenticationToken(userId, null, null);
            authentication.setDetails(new WebAuthenticationDetailsSource().buildDetails(request));
            SecurityContextHolder.getContext().setAuthentication(authentication);

            // 设置线程上下文中的用户ID，供业务层和日志使用
            UserContext.setCurrentUserId(userId);
            // 设置 MDC 中的 userId，供日志链路追踪
            TraceContext.setUserId(userId);
        } catch (Exception e) {
            log.error("Cannot set user authentication", e);
            sendUnauthorized(response, 40101, "Token 解析失败");
            return;
        }

        try {
            filterChain.doFilter(request, response);
        } finally {
            // 请求结束，清除线程上下文，防止内存泄漏
            UserContext.clear();
        }
    }

    /**
     * 从 Authorization: Bearer <token> 提取 JWT
     */
    private String extractToken(HttpServletRequest request) {
        String bearerToken = request.getHeader("Authorization");
        if (StringUtils.hasText(bearerToken) && bearerToken.startsWith("Bearer ")) {
            return bearerToken.substring(7);
        }
        return null;
    }

    /**
     * 检查路径是否在白名单中
     */
    private boolean isWhitelisted(String requestPath) {
        return WHITELIST_PATHS.stream()
                .anyMatch(pattern -> pathMatcher.match(pattern, requestPath));
    }

    /**
     * 返回 401 未认证错误（JSON 格式，安全序列化）
     */
    private void sendUnauthorized(HttpServletResponse response, int code, String message) throws IOException {
        response.setStatus(HttpServletResponse.SC_UNAUTHORIZED);
        response.setContentType("application/json;charset=UTF-8");
        java.util.Map<String, Object> errorResponse = new java.util.LinkedHashMap<>();
        errorResponse.put("code", code);
        errorResponse.put("message", message);
        errorResponse.put("data", null);
        response.getWriter().write(objectMapper.writeValueAsString(errorResponse));
    }

    @Override
    public int getOrder() {
        // 位于 UsernamePasswordAuthenticationFilter (≈1500) 之前
        return 1400;
    }
}
