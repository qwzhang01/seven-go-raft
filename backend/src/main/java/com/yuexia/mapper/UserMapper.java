package com.yuexia.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.yuexia.entity.User;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Select;

@Mapper
public interface UserMapper extends BaseMapper<User> {

    @Select("SELECT * FROM users WHERE openid = #{openid} LIMIT 1")
    User findByOpenid(String openid);

    @Select("SELECT * FROM users WHERE phone = #{phone} LIMIT 1")
    User findByPhone(String phone);
}
