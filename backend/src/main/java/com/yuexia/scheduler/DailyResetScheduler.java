package com.yuexia.scheduler;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.yuexia.entity.User;
import com.yuexia.mapper.UserMapper;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import java.util.List;

/**
 * 每日消息限额重置定时任务
 * 每天零点（00:00）将所有用户的 today_message_count 归零
 */
@Slf4j
@Component
@EnableScheduling
public class DailyResetScheduler {

    private final UserMapper userMapper;

    public DailyResetScheduler(UserMapper userMapper) {
        this.userMapper = userMapper;
    }

    /**
     * 每天零点执行：重置所有用户的今日消息计数
     */
    @Scheduled(cron = "0 0 0 * * ?")
    public void resetDailyMessageCount() {
        log.info("Daily message count reset started...");

        // 查询所有 today_message_count > 0 的用户
        List<User> users = userMapper.selectList(
                new LambdaQueryWrapper<User>()
                        .gt(User::getTodayMessageCount, 0)
        );

        if (users.isEmpty()) {
            log.info("No users to reset. Daily reset skipped.");
            return;
        }

        int count = users.size();
        for (User user : users) {
            user.setTodayMessageCount(0);
            userMapper.updateById(user);
        }

        log.info("Daily message count reset completed. {} users reset.", count);
    }
}