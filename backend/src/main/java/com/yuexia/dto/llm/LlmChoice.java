package com.yuexia.dto.llm;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class LlmChoice {
    private Integer index;
    private LlmMessage message;
    private String finishReason;
}
