package com.yuexia.config;

import com.yuexia.common.filter.AccessLogFilter;
import com.yuexia.common.filter.TraceIdFilter;
import com.yuexia.security.JwtAuthenticationFilter;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.config.annotation.authentication.configuration.AuthenticationConfiguration;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;

import java.util.List;

/**
 * Spring Security 配置
 * - JWT 认证链路
 * - 白名单放行
 * - 其余路径需认证
 * - 移除 X-User-Id Header 模拟逻辑
 */
@Configuration
@EnableWebSecurity
public class SecurityConfig {

    private final JwtAuthenticationFilter jwtAuthenticationFilter;
    private final AccessLogFilter accessLogFilter;
    private final TraceIdFilter traceIdFilter;

    public SecurityConfig(JwtAuthenticationFilter jwtAuthenticationFilter,
                          AccessLogFilter accessLogFilter,
                          TraceIdFilter traceIdFilter) {
        this.jwtAuthenticationFilter = jwtAuthenticationFilter;
        this.accessLogFilter = accessLogFilter;
        this.traceIdFilter = traceIdFilter;
    }

    @Bean
    public SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {
        http
                // CORS 配置
                .cors(cors -> cors.configurationSource(corsConfigurationSource()))
                // 禁用 CSRF（使用 JWT，无需 CSRF 保护）
                .csrf(AbstractHttpConfigurer::disable)
                // 无状态 Session（JWT 方案）
                .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
                // 路由授权
                .authorizeHttpRequests(auth -> auth
                        // ===== 白名单路径 =====
                        .requestMatchers("/v1/auth/**").permitAll()
                        .requestMatchers("/v1/subscriptions/callback").permitAll()
                        // OPTIONS 请求放行
                        .requestMatchers(HttpMethod.OPTIONS, "/**").permitAll()
                        // ===== 其余路径需认证 =====
                        .anyRequest().authenticated()
                )
                // 添加链路追踪过滤器（最先执行，生成 traceId 写入 MDC）
                .addFilterBefore(traceIdFilter, UsernamePasswordAuthenticationFilter.class)
                // 添加访问日志过滤器（记录完整请求生命周期）
                .addFilterBefore(accessLogFilter, UsernamePasswordAuthenticationFilter.class)
                // 添加 JWT 过滤器（在 UsernamePasswordAuthenticationFilter 之前）
                .addFilterBefore(jwtAuthenticationFilter, UsernamePasswordAuthenticationFilter.class);

        return http.build();
    }

    @Bean
    public PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder();
    }

    @Bean
    public AuthenticationManager authenticationManager(AuthenticationConfiguration authConfig) throws Exception {
        return authConfig.getAuthenticationManager();
    }

    @Bean
    public CorsConfigurationSource corsConfigurationSource() {
        CorsConfiguration config = new CorsConfiguration();
        config.setAllowedOriginPatterns(List.of("*"));
        config.setAllowedMethods(List.of("GET", "POST", "PUT", "DELETE", "PATCH", "OPTIONS"));
        config.setAllowedHeaders(List.of("*"));
        config.setAllowCredentials(true);
        config.setMaxAge(3600L);

        UrlBasedCorsConfigurationSource source = new UrlBasedCorsConfigurationSource();
        source.registerCorsConfiguration("/**", config);
        return source;
    }
}
