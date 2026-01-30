# Raft 分布式共识库 - 学习文档

> 🎓 从零开始学习 Raft 共识算法，深入理解这个生产级 Go 实现

<p align="center">
  <img src="https://raft.github.io/logo/annie-solo.png" alt="Raft Logo" width="200"/>
</p>

## 📚 文档目录

| 序号 | 文档 | 内容 | 适合人群 |
|:---:|------|------|---------|
| 01 | [Raft 理论详解](./01-raft-theory.md) | 分布式系统基础、Raft 算法原理、图解工作流程 | 🌱 初学者 |
| 02 | [Go 语言基础](./02-go-basics.md) | Go 语法、并发编程、本库使用的关键特性 | 🌱 Go 新手 |
| 03 | [代码详解](./03-code-walkthrough.md) | 逐文件解析、核心函数分析、模块交互图 | 🌿 进阶者 |
| 04 | [快速入门指南](./04-quickstart.md) | API 使用、完整示例、生产配置 | 🌿 开发者 |
| 05 | [常见问题与面试题](./05-interview-questions.md) | FAQ、基础/进阶面试题、系统设计 | 🌳 求职者 |

---

## 🌟 库的功能和优势

### 功能特性

```
✅ 完整的 Raft 实现
   ├── Leader 选举（带 Pre-Vote 优化）
   ├── 日志复制（带快速回退优化）
   ├── 安全性保证
   └── 日志压缩（快照机制）

✅ 生产级特性
   ├── Pre-Vote 机制 - 防止网络分区导致的 Term 爆炸
   ├── Check Quorum - Leader 主动检测多数派支持，防止脑裂
   ├── RPC 超时控制 - 防止 goroutine 泄漏
   ├── CRC32 校验 - 数据完整性验证
   └── 监控指标 - 选举次数、复制延迟等

✅ 易于使用
   ├── 简洁的 API（5 个核心方法）
   ├── 清晰的代码结构
   ├── 详细的中文注释
   └── 完整的测试覆盖
```

### 与其他实现的对比

| 特性 | 本库 | etcd/raft | hashicorp/raft |
|-----|:----:|:---------:|:--------------:|
| 代码量 | ~1500 行 | ~10000 行 | ~8000 行 |
| 学习难度 | ⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐ |
| Pre-Vote | ✅ | ✅ | ✅ |
| Check Quorum | ✅ | ✅ | ✅ |
| Leader Transfer | ❌ | ✅ | ✅ |
| Learner 节点 | ❌ | ✅ | ✅ |
| ReadIndex | ❌ | ✅ | ❌ |
| 适用场景 | 学习/小型项目 | 大规模生产 | 中等规模生产 |

### 核心优势

1. **🎯 易于理解**
   - 代码结构清晰，每个文件职责单一
   - 详细的中文注释和文档
   - 适合学习 Raft 算法原理

2. **🛡️ 生产可用**
   - 包含 Pre-Vote、Check Quorum 等生产级特性
   - 经过充分测试
   - 参考 MIT 6.824 课程标准

3. **🔌 易于集成**
   - 最小外部依赖
   - 简洁的 API 设计
   - 可配置的超时参数

---

## 🚀 快速开始

### 安装

```bash
go get github.com/raft-go/raft
```

### 最小示例

```go
package main

import (
    "fmt"
    "github.com/raft-go/raft/raft"
)

func main() {
    // 1. 创建节点列表
    peers := []*raft.ClientEnd{
        raft.NewClientEnd("localhost:8000"),
        raft.NewClientEnd("localhost:8001"),
        raft.NewClientEnd("localhost:8002"),
    }

    // 2. 创建 Raft 节点
    applyCh := make(chan raft.ApplyMsg, 100)
    rf := raft.Make(peers, 0, raft.NewPersister(), applyCh)
    defer rf.Kill()

    // 3. 处理已提交的命令
    go func() {
        for msg := range applyCh {
            if msg.CommandValid {
                fmt.Printf("Applied: %v\n", msg.Command)
            }
        }
    }()

    // 4. 提交命令（需要是 Leader）
    if index, term, ok := rf.Start("Hello"); ok {
        fmt.Printf("Submitted at index %d, term %d\n", index, term)
    }
}
```

### API 一览

```go
// 创建节点
rf := raft.Make(peers, me, persister, applyCh)
rf := raft.MakeWithConfig(peers, me, persister, applyCh, config)

// 提交命令（仅 Leader 有效）
index, term, isLeader := rf.Start(command)

// 获取状态
term, isLeader := rf.GetState()
leaderId := rf.GetLeaderId()

// 创建快照
rf.Snapshot(index, snapshotData)

// 关闭节点
rf.Kill()
```

---

## 📖 学习路径

### 🌱 初学者路径（1-2 天）

```
Day 1:
├── 阅读 [01-raft-theory.md] 了解 Raft 原理
├── 观看 Raft 可视化演示 (raft.github.io)
└── 尝试运行示例代码

Day 2:
├── 阅读 [02-go-basics.md] 掌握 Go 基础
├── 阅读 [04-quickstart.md] 学习 API 使用
└── 自己搭建一个 3 节点集群
```

### 🌿 进阶者路径（3-5 天）

```
Day 1-2:
├── 精读 [03-code-walkthrough.md]
├── 对照源码理解每个函数
└── 画出自己的模块交互图

Day 3-4:
├── 基于这个库实现一个分布式服务
├── 尝试各种故障场景（网络分区、节点宕机）
└── 分析日志理解 Raft 行为

Day 5:
├── 阅读 [05-interview-questions.md] 准备面试
├── 总结自己的理解
└── 尝试优化或扩展这个库
```

### 🌳 专家路径（1-2 周）

```
Week 1:
├── 完成 MIT 6.824 Lab 2 (Raft)
├── 对比本库实现和自己的实现
├── 研究 etcd/raft 源码

Week 2:
├── 实现本库缺失的特性（如 ReadIndex）
├── 进行性能测试和优化
├── 撰写技术博客分享
```

---

## 🔧 项目结构

```
raft-go/
├── raft/                    # 核心库
│   ├── types.go            # 类型定义
│   ├── raft.go             # 主入口
│   ├── election.go         # 选举逻辑
│   ├── log.go              # 日志管理
│   ├── rpc.go              # RPC 客户端
│   ├── rpc_handlers.go     # RPC 处理器
│   ├── persister.go        # 持久化
│   └── util.go             # 工具函数
│
├── examples/               # 示例
│   └── kvstore/           # 分布式 KV 存储示例
│
├── cmd/                    # 命令行工具
│   ├── raft-demo/         # 演示服务器
│   └── raft-client/       # 演示客户端
│
├── docs/                   # 📚 学习文档（你在这里！）
│   ├── README.md          # 文档目录（本文件）
│   ├── 01-raft-theory.md  # Raft 理论
│   ├── 02-go-basics.md    # Go 基础
│   ├── 03-code-walkthrough.md # 代码详解
│   ├── 04-quickstart.md   # 快速入门
│   └── 05-interview-questions.md # 面试题
│
└── README.md              # 项目说明
```

---

## 🎯 适用场景

### ✅ 推荐使用

- 学习 Raft 算法原理
- 小型分布式系统
- 原型开发和验证
- 教学和培训

### ⚠️ 谨慎使用

- 大规模生产环境（建议用 etcd/raft）
- 需要高级特性（Leader Transfer、Learner 等）
- 对延迟极其敏感的场景

---

## 📚 参考资源

### 官方资源

- [Raft 论文 (PDF)](https://raft.github.io/raft.pdf)
- [Raft 可视化演示](https://raft.github.io/)
- [MIT 6.824 课程](https://pdos.csail.mit.edu/6.824/)

### 延伸阅读

- [etcd/raft 源码](https://github.com/etcd-io/raft)
- [TiKV Raft 优化实践](https://pingcap.com/blog/)
- [Diego Ongaro 博士论文](https://web.stanford.edu/~ouster/cgi-bin/papers/OngaroPhD.pdf)

---

## 🤝 贡献指南

欢迎提交 Issue 和 Pull Request！

- 发现 bug？提交 Issue
- 文档不清晰？提交 PR 改进
- 有新功能建议？欢迎讨论

---

## 📜 许可证

MIT License - 自由使用，无需担心授权问题。

---

<p align="center">
  <b>祝你学习愉快！🎉</b>
</p>
