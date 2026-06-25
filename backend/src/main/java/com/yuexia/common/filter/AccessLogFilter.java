package com.yuexia.common.filter;

import com.yuexia.common.context.TraceContext;
import com.yuexia.common.context.UserContext;
import com.yuexia.util.DateTimeUtil;
import com.yuexia.util.JsonUtil;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.ServletOutputStream;
import jakarta.servlet.WriteListener;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpServletResponseWrapper;
import jakarta.validation.constraints.NotNull;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.core.Ordered;
import org.springframework.lang.NonNull;
import org.springframework.util.AntPathMatcher;
import org.springframework.util.StringUtils;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;
import org.springframework.web.util.ContentCachingRequestWrapper;
import org.springframework.web.util.WebUtils;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.OutputStreamWriter;
import java.io.PrintWriter;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.time.LocalDateTime;
import java.util.Arrays;
import java.util.Enumeration;
import java.util.List;

/**
 * 访问日志过滤器，用于记录 HTTP 请求和响应的详细信息。
 * <p>
 * 记录信息包括：
 * <ul>
 *   <li>请求 URL 和方法</li>
 *   <li>响应状态码</li>
 *   <li>请求处理耗时</li>
 *   <li>请求头和响应体</li>
 *   <li>线程上下文（UserContext）</li>
 * </ul>
 * <p>
 * 响应体记录使用分流输出（Tee Stream），支持 SSE / AI 流式场景，
 * 缓存上限 1MB，超限自动截断。
 * <p>
 * 实现 Ordered 接口以支持 Spring Security 的 addFilterBefore/addFilterAfter。
 *
 * @author Seven AI Team
 */
@Slf4j
@Component
public class AccessLogFilter extends OncePerRequestFilter implements Ordered {

    private static final int MAX_CACHE_SIZE = 1024 * 1024; // 1MB

    private final List<String> EXCLUDE_PATHS = Arrays.asList(
            "/favicon.ico",
            "/webjars/**",
            "/static/**",
            "/v3/api-docs/**",
            "/swagger-ui/**",
            "/doc.html"
    );

    private final AntPathMatcher pathMatcher = new AntPathMatcher();

    @Override
    protected boolean shouldNotFilter(HttpServletRequest request) {
        String servletPath = request.getServletPath();
        return EXCLUDE_PATHS.stream()
                .anyMatch(pattern -> pathMatcher.match(pattern, servletPath));
    }

    @Override
    protected void doFilterInternal(@NonNull HttpServletRequest request,
                                    @NonNull HttpServletResponse response,
                                    @NotNull FilterChain filterChain) throws ServletException, IOException {
        LocalDateTime startDate = LocalDateTime.now();

        // multipart 请求不缓存请求体，避免 OOM
        boolean isMultipart = request.getContentType() != null
                && request.getContentType().toLowerCase().startsWith("multipart/");

        HttpServletRequest actualRequest;
        if (isMultipart) {
            actualRequest = request;
        } else {
            ContentCachingRequestWrapper wrapper = WebUtils.getNativeRequest(
                    request, ContentCachingRequestWrapper.class);
            actualRequest = wrapper != null ? wrapper : new ContentCachingRequestWrapper(request);
        }

        StreamingCachingResponseWrapper responseWrapper = WebUtils.getNativeResponse(
                response, StreamingCachingResponseWrapper.class);
        if (responseWrapper == null) {
            responseWrapper = new StreamingCachingResponseWrapper(response, MAX_CACHE_SIZE);
        }

        try {
            filterChain.doFilter(actualRequest, responseWrapper);
        } finally {
            logAccess(startDate, actualRequest, responseWrapper, isMultipart);
        }
    }

    // ==================== 日志记录 ====================

    private void logAccess(LocalDateTime startDate, HttpServletRequest request,
                           StreamingCachingResponseWrapper responseWrapper, boolean isMultipart) {
        LocalDateTime endDate = LocalDateTime.now();

        String requestBody = resolveRequestBody(request, isMultipart);
        String responseBody = resolveResponseBody(responseWrapper);

        log.info("""
                        \nAccessLog traceLog:
                        === 请求信息 ===
                        traceId: {}
                        URL: {} {}
                        请求体: {}
                        响应体: {}
                        开始时间: {}
                        结束时间: {}
                        耗时: {} ms
                        请求头: {}
                        线程上下文：{}""",
                TraceContext.getTraceId(),
                request.getMethod(), getRequestURI(request),
                requestBody, responseBody,
                DateTimeUtil.NORM_DATETIME_MS_FORMATTER.format(startDate),
                DateTimeUtil.NORM_DATETIME_MS_FORMATTER.format(endDate),
                Duration.between(startDate, endDate).toMillis(),
                getHeaders(request),
                JsonUtil.obj2String(UserContext.getCurrentUserId()));
    }

    private String resolveRequestBody(HttpServletRequest request, boolean isMultipart) {
        if (isMultipart) {
            return "[multipart/form-data 文件上传请求，已跳过请求体缓存]";
        }
        String contentType = request.getContentType();
        if (contentType == null || !contentType.toLowerCase().startsWith(MediaType.APPLICATION_JSON_VALUE)) {
            return "略";
        }
        ContentCachingRequestWrapper wrapper = WebUtils.getNativeRequest(
                request, ContentCachingRequestWrapper.class);
        if (wrapper == null) {
            return "略";
        }
        byte[] body = wrapper.getContentAsByteArray();
        return body.length > 0 ? new String(body, StandardCharsets.UTF_8) : "";
    }

    private String resolveResponseBody(StreamingCachingResponseWrapper responseWrapper) {
        int status = responseWrapper.getStatus();
        String contentType = responseWrapper.getContentType();
        if (contentType == null || !contentType.toLowerCase().startsWith(MediaType.APPLICATION_JSON_VALUE)) {
            return "略";
        }
        byte[] cached = responseWrapper.getCachedContent();
        if (cached == null || cached.length == 0) {
            return "";
        }
        if (responseWrapper.isCacheLimitExceeded()) {
            String partial = new String(cached, StandardCharsets.UTF_8);
            return partial.substring(0, Math.min(partial.length(), 500)) + "... [truncated]";
        }
        return new String(cached, StandardCharsets.UTF_8);
    }

    // ==================== 工具方法 ====================

    public static String getRequestURI(HttpServletRequest request) {
        String queryString = request.getQueryString();
        if (queryString == null) {
            return request.getRequestURI();
        }
        return request.getRequestURI() + "?" + queryString;
    }

    public static HttpHeaders getHeaders(HttpServletRequest request) {
        HttpHeaders headers = new HttpHeaders();
        Enumeration<String> names = request.getHeaderNames();
        while (names.hasMoreElements()) {
            String name = names.nextElement();
            if ("cookie".equalsIgnoreCase(name) || "authorization".equalsIgnoreCase(name)) {
                continue;
            }
            String value = request.getHeader(name);
            if (!StringUtils.hasText(value)) {
                continue;
            }
            headers.set(name, URLDecoder.decode(value, StandardCharsets.UTF_8));
        }
        return headers;
    }

    // ==================== 流式响应包装器 ====================

    /**
     * 支持流式传输的响应包装器。
     * <p>
     * 数据同时写入原始流（实时发送给客户端）和缓存（用于日志记录），
     * 限制缓存上限避免 SSE / AI 长连接 OOM。
     */
    @Slf4j
    public static class StreamingCachingResponseWrapper extends HttpServletResponseWrapper {

        private final ByteArrayOutputStream cachedContent;
        private final int maxCacheSize;
        private boolean cacheLimitExceeded = false;
        private ServletOutputStream outputStream;
        private PrintWriter writer;

        public StreamingCachingResponseWrapper(HttpServletResponse response, int maxCacheSize) {
            super(response);
            this.maxCacheSize = maxCacheSize;
            this.cachedContent = new ByteArrayOutputStream(Math.min(maxCacheSize > 0 ? maxCacheSize : 1024, 1024));
        }

        @Override
        public ServletOutputStream getOutputStream() throws IOException {
            if (this.outputStream == null) {
                this.outputStream = new StreamingServletOutputStream(
                        super.getOutputStream(), this.cachedContent, this.maxCacheSize);
            }
            return this.outputStream;
        }

        @Override
        public PrintWriter getWriter() throws IOException {
            if (this.writer == null) {
                this.writer = new PrintWriter(
                        new OutputStreamWriter(getOutputStream(), getCharacterEncoding()));
            }
            return this.writer;
        }

        @Override
        public void flushBuffer() throws IOException {
            if (this.writer != null) this.writer.flush();
            if (this.outputStream != null) this.outputStream.flush();
            super.flushBuffer();
        }

        public byte[] getCachedContent() {
            return this.cachedContent.toByteArray();
        }

        public boolean isCacheLimitExceeded() {
            return this.cacheLimitExceeded;
        }

        private class StreamingServletOutputStream extends ServletOutputStream {

            private final ServletOutputStream targetStream;
            private final ByteArrayOutputStream cacheStream;
            private final int maxSize;

            StreamingServletOutputStream(ServletOutputStream targetStream,
                                        ByteArrayOutputStream cacheStream, int maxSize) {
                this.targetStream = targetStream;
                this.cacheStream = cacheStream;
                this.maxSize = maxSize;
            }

            @Override
            public void write(int b) throws IOException {
                targetStream.write(b);
                if (maxSize == 0 || cacheStream.size() < maxSize) {
                    cacheStream.write(b);
                } else if (!cacheLimitExceeded) {
                    cacheLimitExceeded = true;
                    log.debug("Response cache limit exceeded: {} bytes", maxSize);
                }
            }

            @Override
            public void write(byte[] b, int off, int len) throws IOException {
                targetStream.write(b, off, len);
                if (maxSize == 0) {
                    cacheStream.write(b, off, len);
                } else {
                    int currentSize = cacheStream.size();
                    if (currentSize < maxSize) {
                        int remaining = maxSize - currentSize;
                        int toWrite = Math.min(len, remaining);
                        cacheStream.write(b, off, toWrite);
                        if (toWrite < len && !cacheLimitExceeded) {
                            cacheLimitExceeded = true;
                            log.debug("Response cache limit exceeded: {} bytes", maxSize);
                        }
                    }
                }
            }

            @Override
            public void flush() throws IOException { targetStream.flush(); }

            @Override
            public void close() throws IOException { targetStream.close(); }

            @Override
            public boolean isReady() { return targetStream.isReady(); }

            @Override
            public void setWriteListener(WriteListener writeListener) {
                targetStream.setWriteListener(writeListener);
            }
        }
    }

    @Override
    public int getOrder() {
        // 位于 JwtAuthenticationFilter (1400) 之前
        return 1300;
    }
}
