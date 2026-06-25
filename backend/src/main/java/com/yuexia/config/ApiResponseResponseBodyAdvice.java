package com.yuexia.config;

import com.yuexia.dto.ApiResponse;
import com.yuexia.util.JsonUtil;
import org.springframework.core.MethodParameter;
import org.springframework.core.io.Resource;
import org.springframework.http.MediaType;
import org.springframework.http.converter.HttpMessageConverter;
import org.springframework.http.server.ServerHttpRequest;
import org.springframework.http.server.ServerHttpResponse;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.servlet.mvc.method.annotation.ResponseBodyAdvice;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;

/**
 * 全局响应体包装。
 * <p>
 * Controller 只返回业务 VO / DTO / List，不手动包装 ApiResponse。
 * <p>
 * 排除类型（直接透传，不包装）：
 * - ApiResponse<?>（已包装）
 * - SseEmitter（流式响应）
 * - Resource（文件下载）
 * - byte[]（二进制数据）
 * <p>
 * 特殊处理：String 返回值需手动设置 Content-Type 并序列化为 JSON，
 * 因为 Spring MVC 对 String 返回值使用 StringHttpMessageConverter，
 * 不会走 JSON 序列化路径。
 *
 * @author Seven AI Team
 */
@RestControllerAdvice
public class ApiResponseResponseBodyAdvice implements ResponseBodyAdvice<Object> {

    @Override
    public boolean supports(MethodParameter returnType, Class<? extends HttpMessageConverter<?>> converterType) {
        return true;
    }

    @Override
    public Object beforeBodyWrite(Object body,
                                  MethodParameter returnType,
                                  MediaType selectedContentType,
                                  Class<? extends HttpMessageConverter<?>> selectedConverterType,
                                  ServerHttpRequest request,
                                  ServerHttpResponse response) {
        // null → 成功空响应
        if (body == null) {
            return ApiResponse.ok();
        }
        // 已包装 → 直接返回
        if (body instanceof ApiResponse<?>) {
            return body;
        }
        // 流式 / 文件 / 二进制 → 直接透传
        if (body instanceof SseEmitter || body instanceof Resource || body instanceof byte[]) {
            return body;
        }
        // String → 需手动设置 Content-Type 并序列化
        if (body instanceof String stringBody) {
            response.getHeaders().setContentType(MediaType.APPLICATION_JSON);
            return JsonUtil.obj2String(ApiResponse.ok(stringBody));
        }
        // 其他类型 → 统一包装
        return ApiResponse.ok(body);
    }
}
