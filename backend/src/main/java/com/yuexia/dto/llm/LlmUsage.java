package com.yuexia.dto.llm;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class LlmUsage {
    private Integer promptTokens;
    private Integer completionTokens;
    private int totalTokens = 0;
}
