package com.yuexia.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 发送消息请求 DTO
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
@JsonInclude(JsonInclude.Include.NON_NULL)
public class SendMessageRequest {

    /** 消息内容 */
    private String content;

    /** 消息类型：text（默认）/ image */
    @Builder.Default
    private String type = "text";

    // 手动实现包含默认值的构造函数
    public SendMessageRequest(String content) {
        this.content = content;
        this.type = "text";
    }
}
