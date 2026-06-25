package com.yuexia.dto.llm;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class LlmResponse {
    private String id;
    private String object;
    private Long created;
    private String model;
    private List<LlmChoice> choices;
    private LlmUsage usage;
}
