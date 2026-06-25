package com.yuexia.config;

import com.baomidou.mybatisplus.core.handlers.MetaObjectHandler;
import com.yuexia.common.context.UserContext;
import lombok.extern.slf4j.Slf4j;
import org.apache.ibatis.reflection.MetaObject;
import org.springframework.stereotype.Component;

import java.time.LocalDateTime;

/**
 * MyBatis-Plus 自动填充 —— 全局公共字段
 * <p>
 * 自动填充字段：
 * - isDeleted：软删除标记，插入时默认 false
 * - createdAt：创建时间，插入时填充当前时间
 * - updatedAt：更新时间，插入和更新时填充当前时间
 * - createdBy：创建人 ID，插入时从 UserContext 获取当前用户 ID；匿名时回退为 "system"
 * - updatedBy：更新人 ID，插入和更新时从 UserContext 获取当前用户 ID；匿名时回退为 "system"
 */
@Slf4j
@Component
public class MybatisMetaHandler implements MetaObjectHandler {

    private static final String FIELD_DELETED = "isDeleted";
    private static final String FIELD_CREATED_AT = "createdAt";
    private static final String FIELD_UPDATED_AT = "updatedAt";
    private static final String FIELD_CREATED_BY = "createdBy";
    private static final String FIELD_UPDATED_BY = "updatedBy";

    @Override
    public void insertFill(MetaObject metaObject) {
        LocalDateTime now = LocalDateTime.now();
        Long userId = UserContext.getCurrentUserId();

        // 软删除标记：插入时默认 false
        this.strictInsertFill(metaObject, FIELD_DELETED, Boolean.class, false);

        // 时间字段
        this.strictInsertFill(metaObject, FIELD_CREATED_AT, LocalDateTime.class, now);
        this.strictInsertFill(metaObject, FIELD_UPDATED_AT, LocalDateTime.class, now);

        // 操作人字段：从 UserContext 获取，匿名时回退为 "system"
        String operator = resolveOperator(userId);
        this.strictInsertFill(metaObject, FIELD_CREATED_BY, String.class, operator);
        this.strictInsertFill(metaObject, FIELD_UPDATED_BY, String.class, operator);
    }

    @Override
    public void updateFill(MetaObject metaObject) {
        LocalDateTime now = LocalDateTime.now();
        Long userId = UserContext.getCurrentUserId();

        // 更新时间
        this.strictUpdateFill(metaObject, FIELD_UPDATED_AT, LocalDateTime.class, now);

        // 更新人
        this.strictUpdateFill(metaObject, FIELD_UPDATED_BY, String.class, resolveOperator(userId));
    }

    /**
     * 解析操作人 ID。
     * 有登录用户时返回其 userId 的字符串形式；匿名/系统流程回退为 "system"。
     */
    private String resolveOperator(Long userId) {
        if (userId != null) {
            return String.valueOf(userId);
        }
        return "system";
    }
}
