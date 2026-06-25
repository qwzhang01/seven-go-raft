package com.yuexia.config;

import com.yuexia.dto.ApiResponse;
import com.yuexia.exception.BusinessException;
import com.yuexia.exception.ErrorCode;
import com.yuexia.exception.LlmException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.ConstraintViolationException;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.core.AuthenticationException;
import org.springframework.validation.BindException;
import org.springframework.validation.FieldError;
import org.springframework.web.HttpRequestMethodNotSupportedException;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.MissingServletRequestParameterException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.method.annotation.MethodArgumentTypeMismatchException;
import org.springframework.http.converter.HttpMessageNotReadableException;

import java.io.IOException;
import java.util.stream.Collectors;

/**
 * Global exception handler
 * <p>
 * Exception handling priority (from specific to general):
 * 1. BusinessException — business logic errors with ErrorCode
 * 2. LlmException — AI model call failures
 * 3. AuthenticationException / AccessDeniedException — Spring Security auth errors
 * 4. Validation exceptions — parameter validation errors (40002)
 * 5. Servlet exceptions — request method / body parsing errors
 * 6. IOException — client disconnect (Broken pipe) degraded to debug
 * 7. Fallback Exception — unknown errors (50003)
 */
@Slf4j
@RestControllerAdvice
public class GlobalExceptionHandler {

    // ===== 1. BusinessException =====

    /**
     * Business exception → extract ErrorCode to construct ApiResponse
     * HTTP status comes from ErrorCode.httpStatus
     */
    @ExceptionHandler(BusinessException.class)
    public ResponseEntity<ApiResponse<Void>> handleBusinessException(BusinessException e) {
        log.warn("Business exception: code={}, message={}, detail={}",
                e.getErrorCode() != null ? e.getErrorCode().getCode() : "N/A",
                e.getMessage(),
                e.getDetail(), e);
        int httpStatus = e.getHttpStatus();
        return ResponseEntity.status(httpStatus)
                .body(e.getErrorCode() != null
                        ? ApiResponse.error(e.getErrorCode(), e.getDetail())
                        : ApiResponse.error(0, e.getMessage()));
    }

    // ===== 2. LlmException =====

    /**
     * LLM exception → 503 Service Unavailable + AI model error message
     */
    @ExceptionHandler(LlmException.class)
    public ResponseEntity<ApiResponse<Void>> handleLlmException(LlmException e) {
        log.error("LLM error: protocol={}, status={}", e.getProtocol(), e.getStatusCode(), e);
        return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE)
                .body(ApiResponse.error(ErrorCode.LLM_CALL_FAILED, e.getResponseSnippet()));
    }

    // ===== 3. Spring Security exceptions =====

    /**
     * Authentication exception → 401 Unauthorized
     * Triggered when JWT is invalid/missing and request reaches Spring Security filter chain
     */
    @ExceptionHandler(AuthenticationException.class)
    public ResponseEntity<ApiResponse<Void>> handleAuthenticationException(AuthenticationException e) {
        log.warn("Authentication failed: {}", e.getMessage());
        return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                .body(ApiResponse.error(ErrorCode.TOKEN_INVALID));
    }

    /**
     * Access denied exception → 403 Forbidden
     * Triggered when authenticated user lacks required permissions
     */
    @ExceptionHandler(AccessDeniedException.class)
    public ResponseEntity<ApiResponse<Void>> handleAccessDeniedException(AccessDeniedException e) {
        log.warn("Access denied: {}", e.getMessage());
        return ResponseEntity.status(HttpStatus.FORBIDDEN)
                .body(ApiResponse.error(ErrorCode.ACCESS_DENIED));
    }

    // ===== 4. Parameter validation exceptions =====

    /**
     * @Valid / @RequestBody validation failure → 400 + 40002 + field error details
     */
    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ResponseEntity<ApiResponse<Void>> handleValidationException(MethodArgumentNotValidException e) {
        String details = e.getBindingResult().getFieldErrors().stream()
                .map(fe -> fe.getField() + ": " + fe.getDefaultMessage())
                .collect(Collectors.joining("; "));
        log.warn("Validation failed: {}", details);
        return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                .body(ApiResponse.error(ErrorCode.PARAM_VALIDATION_FAILED, details));
    }

    /**
     * Form bind exception → 400 + 40002 + field error details
     */
    @ExceptionHandler(BindException.class)
    public ResponseEntity<ApiResponse<Void>> handleBindException(BindException e) {
        String details = e.getFieldErrors().stream()
                .map(fe -> fe.getField() + ": " + fe.getDefaultMessage())
                .collect(Collectors.joining("; "));
        log.warn("Bind validation failed: {}", details);
        return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                .body(ApiResponse.error(ErrorCode.PARAM_VALIDATION_FAILED, details));
    }

    /**
     * @Validated constraint violation (path/query params) → 400 + 40002
     */
    @ExceptionHandler(ConstraintViolationException.class)
    public ResponseEntity<ApiResponse<Void>> handleConstraintViolationException(ConstraintViolationException e) {
        String details = e.getConstraintViolations().stream()
                .map(cv -> {
                    String path = cv.getPropertyPath().toString();
                    // Extract the last segment (method parameter name) from property path
                    String paramName = path.contains(".")
                            ? path.substring(path.lastIndexOf('.') + 1)
                            : path;
                    return paramName + ": " + cv.getMessage();
                })
                .collect(Collectors.joining("; "));
        log.warn("Constraint violation: {}", details);
        return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                .body(ApiResponse.error(ErrorCode.PARAM_VALIDATION_FAILED, details));
    }

    /**
     * Request parameter type mismatch → 400 + 40002
     * e.g. passing "abc" for an Integer parameter
     */
    @ExceptionHandler(MethodArgumentTypeMismatchException.class)
    public ResponseEntity<ApiResponse<Void>> handleTypeMismatchException(MethodArgumentTypeMismatchException e) {
        String detail = String.format("Parameter '%s' should be of type '%s'",
                e.getName(),
                e.getRequiredType() != null ? e.getRequiredType().getSimpleName() : "unknown");
        log.warn("Parameter type mismatch: {}", detail);
        return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                .body(ApiResponse.error(ErrorCode.PARAM_VALIDATION_FAILED, detail));
    }

    /**
     * Missing required request parameter → 400 + 40002
     */
    @ExceptionHandler(MissingServletRequestParameterException.class)
    public ResponseEntity<ApiResponse<Void>> handleMissingParamException(MissingServletRequestParameterException e) {
        String detail = String.format("Missing required parameter: '%s' (type: %s)",
                e.getParameterName(), e.getParameterType());
        log.warn("Missing request parameter: {}", detail);
        return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                .body(ApiResponse.error(ErrorCode.PARAM_VALIDATION_FAILED, detail));
    }

    // ===== 5. Servlet / request parsing exceptions =====

    /**
     * Unsupported HTTP method → 405 Method Not Allowed
     */
    @ExceptionHandler(HttpRequestMethodNotSupportedException.class)
    public ResponseEntity<ApiResponse<Void>> handleMethodNotSupported(HttpRequestMethodNotSupportedException e) {
        String detail = String.format("Request method '%s' not supported. Supported methods: %s",
                e.getMethod(),
                e.getSupportedHttpMethods() != null ? e.getSupportedHttpMethods() : "N/A");
        log.warn("Method not supported: {}", detail);
        return ResponseEntity.status(HttpStatus.METHOD_NOT_ALLOWED)
                .body(ApiResponse.error(ErrorCode.PARAM_VALIDATION_FAILED, detail));
    }

    /**
     * Request body not readable (malformed JSON, etc.) → 400 + 40002
     */
    @ExceptionHandler(HttpMessageNotReadableException.class)
    public ResponseEntity<ApiResponse<Void>> handleMessageNotReadable(HttpMessageNotReadableException e) {
        log.warn("Request body not readable: {}", e.getMessage());
        return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                .body(ApiResponse.error(ErrorCode.PARAM_VALIDATION_FAILED, "请求体解析失败，请检查JSON格式"));
    }

    // ===== 6. IO exceptions =====

    /**
     * IO exception — client disconnect (Broken pipe / Connection reset) degraded to debug log.
     * <p>
     * Common scenarios:
     * <ul>
     *   <li>User refreshes page or closes browser tab</li>
     *   <li>Client network timeout</li>
     *   <li>Client actively cancels request</li>
     * </ul>
     * This is normal network behavior, no alert needed — only debug level logging.
     */
    @ExceptionHandler(IOException.class)
    public ResponseEntity<ApiResponse<Void>> handleIOException(IOException e) {
        String message = e.getMessage();
        if (message != null && (message.contains("Broken pipe")
                || message.contains("Connection reset by peer")
                || message.contains("远程主机强迫关闭了一个现有的连接"))) {
            // Client disconnected — only debug log, no alert
            log.debug("Client connection closed: {}", message);
            return ResponseEntity.status(HttpStatus.OK).build();
        }
        // Other IO exceptions — warn log
        log.warn("IO exception: ", e);
        return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                .body(ApiResponse.error(ErrorCode.INTERNAL_ERROR));
    }

    // ===== 7. Fallback exception =====

    /**
     * Catch-all exception handler → 500 + 50003 internal error
     * <p>
     * Never expose stack trace in production. Only logged at error level.
     */
    @ExceptionHandler(Exception.class)
    public ResponseEntity<ApiResponse<Void>> handleGeneral(Exception e, HttpServletRequest request) {
        log.error("Unhandled exception on {} {}: ", request.getMethod(), request.getRequestURI(), e);
        return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                .body(ApiResponse.error(ErrorCode.INTERNAL_ERROR));
    }
}
