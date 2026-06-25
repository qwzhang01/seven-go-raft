package com.yuexia.exception;

import lombok.Getter;

@Getter
public class LlmException extends RuntimeException {

    private final String protocol;
    private final int statusCode;
    private final String responseSnippet;

    public LlmException(String protocol, int statusCode, String responseSnippet) {
        super("LLM call failed: protocol=" + protocol + ", status=" + statusCode + ", response=" + responseSnippet);
        this.protocol = protocol;
        this.statusCode = statusCode;
        this.responseSnippet = responseSnippet;
    }

    public LlmException(String protocol, String message, Throwable cause) {
        super(message, cause);
        this.protocol = protocol;
        this.statusCode = 0;
        this.responseSnippet = cause.getMessage();
    }
}
