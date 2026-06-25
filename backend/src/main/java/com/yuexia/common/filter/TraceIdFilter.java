package com.yuexia.common.filter;

import com.yuexia.common.context.TraceContext;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import lombok.extern.slf4j.Slf4j;
import org.springframework.core.Ordered;
import org.springframework.lang.NonNull;
import org.springframework.stereotype.Component;
import org.springframework.util.StringUtils;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.util.UUID;

/**
 * 链路追踪过滤器
 * <p>
 * 为每个请求生成唯一的 traceId 并写入 MDC，支持：
 * <ul>
 *   <li>自动生成 traceId（UUID 去中划线，32 位）</li>
 *   <li>从上游服务透传 X-Trace-Id Header</li>
 *   <li>将 traceId 写入响应 Header，方便前端/网关关联</li>
 * </ul>
 * <p>
 * 必须在所有业务过滤器之前执行，确保所有日志都能输出 traceId。
 */
@Slf4j
@Component
public class TraceIdFilter extends OncePerRequestFilter implements Ordered {

    @Override
    protected void doFilterInternal(@NonNull HttpServletRequest request,
                                    @NonNull HttpServletResponse response,
                                    @NonNull FilterChain filterChain) throws ServletException, IOException {
        // 优先从上游 Header 取 traceId，支持跨服务链路追踪
        String traceId = request.getHeader(TraceContext.TRACE_ID_HEADER);
        if (!StringUtils.hasText(traceId)) {
            traceId = generateTraceId();
        }

        try {
            TraceContext.setTraceId(traceId);
            // 将 traceId 写入响应 Header，方便前端/网关关联
            response.setHeader(TraceContext.TRACE_ID_HEADER, traceId);
            filterChain.doFilter(request, response);
        } finally {
            TraceContext.clear();
        }
    }

    /**
     * 生成 32 位无中划线 UUID 作为 traceId
     */
    private String generateTraceId() {
        return UUID.randomUUID().toString().replace("-", "");
    }

    @Override
    public int getOrder() {
        // 最先执行，位于 AccessLogFilter (1300) 之前
        return 1200;
    }
}