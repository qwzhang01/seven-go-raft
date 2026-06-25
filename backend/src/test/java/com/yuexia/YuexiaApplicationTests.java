package com.yuexia;

import org.junit.jupiter.api.Test;

/**
 * 应用冒烟测试占位。
 *
 * <p>注意：完整的 {@code @SpringBootTest} 上下文加载测试需要可用的 MySQL / Redis，
 * 因此默认只保留轻量占位测试，保证 CI 在无外部依赖时也能通过。
 * 接入测试容器（Testcontainers）或 H2 后可替换为真正的上下文加载测试。
 */
class YuexiaApplicationTests {

    @Test
    void contextLoadsPlaceholder() {
        // TODO: 接入 Testcontainers 后改为 @SpringBootTest 上下文加载测试
        org.junit.jupiter.api.Assertions.assertTrue(true);
    }
}
