# Raft 共识算法实现

一个生产级别的 Raft 共识算法 Go 语言实现，灵感来源于 [MIT 6.824 分布式系统课程](https://pdos.csail.mit.edu/6.824/)。

[![Go Report Card](https://goreportcard.com/badge/github.com/raft-go/raft)](https://goreportcard.com/report/github.com/raft-go/raft)
[![GoDoc](https://godoc.org/github.com/raft-go/raft?status.svg)](https://godoc.org/github.com/raft-go/raft)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

## 特性

- **完整的 Raft 实现**：领导者选举、日志复制、安全保证
- **日志压缩**：支持快照以实现高效状态管理
- **快速日志追赶**：优化的回溯机制，实现快速跟随者同步
- **可配置超时**：可自定义的选举和心跳间隔
- **简洁的 API**：易于集成到您的分布式系统中
- **完善的测试**：遵循 MIT 6.824 模式的全面测试套件

## 架构

```
raft/
├── raft.go           # 主要 Raft 结构和初始化
├── types.go          # 核心数据类型和配置
├── election.go       # 领导者选举逻辑
├── log.go            # 日志管理和复制
├── rpc.go            # RPC 客户端/服务器基础设施
├── rpc_handlers.go   # RPC 请求处理器
├── persister.go      # 状态持久化
├── util.go           # 工具函数
└── raft_test.go      # 测试套件

examples/
└── kvstore/          # 示例：复制的键值存储

cmd/
├── raft-demo/        # 演示服务器
└── raft-client/      # 演示客户端
```

## 快速开始

### 安装

```bash
go get github.com/raft-go/raft
```

### 基本用法

```go
// 示例：创建 Raft 集群节点
package main

import "raft"

func main() {
    // 创建对等节点连接
    peers := []*raft.ClientEnd{
        raft.NewClientEnd("localhost:8000"),
        raft.NewClientEnd("localhost:8001"),
        raft.NewClientEnd("localhost:8002"),
    }

    // 创建持久化器和应用通道
    persister := raft.NewPersister()
    applyCh := make(chan raft.ApplyMsg, 100)

    // 创建 Raft 实例
    rf := raft.Make(peers, 0, persister, applyCh)
    defer rf.Kill()

    // 提交命令
    index, term, isLeader := rf.Start("my-command")
    if isLeader {
        // 命令已提交，等待应用
    }
}
```

### 运行演示

启动一个 3 节点集群：

```bash
# 终端 1
go run ./cmd/raft-demo -id 0 -peers "localhost:8000,localhost:8001,localhost:8002"

# 终端 2
go run ./cmd/raft-demo -id 1 -peers "localhost:8000,localhost:8001,localhost:8002"

# 终端 3
go run ./cmd/raft-demo -id 2 -peers "localhost:8000,localhost:8001,localhost:8002"
```

### 运行测试

```bash
go test -v ./raft/...
```

## API 参考

### Raft 方法

| 方法 | 描述 |
|--------|-------------|
| `Make(peers, me, persister, applyCh)` | 创建新的 Raft 实例 |
| `Start(command)` | 提交命令（返回索引、任期、是否为领导者） |
| `GetState()` | 获取当前任期和领导者状态 |
| `GetLeaderId()` | 获取当前领导者 ID（未知时为 -1） |
| `Snapshot(index, snapshot)` | 在给定索引处创建快照 |
| `Kill()` | 关闭此 Raft 实例 |

### ApplyMsg 结构

命令通过 `applyCh` 通道应用：

```
ApplyMsg {
    CommandValid bool        // true 表示命令，false 表示快照
    Command      interface{} // 要应用的命令
    CommandIndex int         // 日志索引
    CommandTerm  int         // 命令的任期

    SnapshotValid bool   // true 表示快照
    Snapshot      []byte // 快照数据
    SnapshotTerm  int
    SnapshotIndex int
}
```

### 配置示例

```
Config {
    ElectionTimeoutMin:      150 * time.Millisecond,
    ElectionTimeoutMax:      300 * time.Millisecond,
    HeartbeatInterval:       50 * time.Millisecond,
    MaxLogEntriesPerRequest: 100,
}
```

## 设计决策

### 领导者选举

- 随机化选举超时（默认 150-300ms）以减少分裂投票
- 未实现预投票阶段（保持与原始 Raft 论文的简单性）
- 在收到有效的 AppendEntries 时重置选举计时器

### 日志复制

- 批量日志条目以提高效率（可配置每个 RPC 的最大条目数）
- 快速回溯：发生冲突时，跟随者返回冲突任期的第一个索引
- 领导者仅提交自己任期内的条目（安全要求）

### 持久化

- 在响应 RPC 之前持久化状态
- Raft 状态和快照的原子保存
- 使用 Gob 编码进行序列化

### 快照

- 服务驱动的快照（服务决定何时创建快照）
- InstallSnapshot RPC 用于慢速跟随者
- 条件快照安装以处理竞态条件

## 与其他实现的比较

| 特性 | 本实现 | etcd/raft | hashicorp/raft |
|---------|---------------------|-----------|----------------|
| 语言 | Go | Go | Go |
| RPC | net/rpc | 自定义 | 自定义 |
| 预投票 | 否 | 是 | 是 |
| 学习者节点 | 否 | 是 | 是 |
| 领导权转移 | 否 | 是 | 是 |
| 复杂度 | 低 | 高 | 高 |

本实现优先考虑清晰度和正确性而非高级功能，非常适合学习和较小规模的部署。

## 参考资料

- [寻找一种可理解的共识算法（Raft 论文）](https://raft.github.io/raft.pdf)
- [MIT 6.824 分布式系统](https://pdos.csail.mit.edu/6.824/)
- [Raft 可视化](https://raft.github.io/)

## 贡献

欢迎贡献！请阅读我们的贡献指南并提交拉取请求。

## 许可证

MIT 许可证 - 详见 [LICENSE](LICENSE) 文件。