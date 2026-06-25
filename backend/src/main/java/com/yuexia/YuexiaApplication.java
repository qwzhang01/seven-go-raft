package com.yuexia;

import org.mybatis.spring.annotation.MapperScan;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.cache.annotation.EnableCaching;
import org.springframework.scheduling.annotation.EnableAsync;

@SpringBootApplication
@EnableAsync
@EnableCaching
@EnableConfigurationProperties
@MapperScan("com.yuexia.mapper")
public class YuexiaApplication {

    public static void main(String[] args) {
        SpringApplication.run(YuexiaApplication.class, args);
    }
}
