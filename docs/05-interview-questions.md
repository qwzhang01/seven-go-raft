# 常见问题与面试题

> 🎯 本文档汇总了关于 Raft 和这个库的常见问题，以及技术面试中经常问到的问题。

## 目录

1. [常见问题 FAQ](#1-常见问题-faq)
2. [基础概念面试题](#2-基础概念面试题)
3. [深入原理面试题](#3-深入原理面试题)
4. [代码实现面试题](#4-代码实现面试题)
5. [系统设计面试题](#5-系统设计面试题)
6. [进阶问题](#6-进阶问题)

---

## 1. 常见问题 FAQ

### Q1: 为什么 Raft 比 Paxos 更容易理解？

**答案**：

Raft 做了几个关键的简化：

| 设计决策 | Raft | Paxos |
|---------|------|-------|
| 领导者 | 强领导者，所有决策由 Leader 做 | 多个 Proposer 可能同时提议 |
| 日志 | 连续的，不允许空洞 | 可能有空洞，需要"补洞" |
| 状态划分 | 明确的三种角色 | 角色划分模糊 |
| 选举 | 明确的选举流程 | 隐式的选举 |

### Q2: 为什么选举超时要随机化？

**答案**：

防止**分裂投票（Split Vote）**：

```
不随机的情况：
节点 A、B、C 同时超时 → 同时发起选举 → 每个只得到自己的票 → 无人当选

随机的情况：
节点 A 在 150ms 超时 → A 发起选举
节点 B 在 200ms 时收到 A 的请求 → B 投票给 A
节点 C 在 180ms 时收到 A 的请求 → C 投票给 A
结果：A 获得多数票当选
```

### Q3: 为什么 Leader 只能提交当前任期的日志？

**答案**：

这是为了保证**安全性**。考虑以下场景：

```
Term 2: Leader S1 复制日志 entry2 到 S2，然后宕机
Term 3: S5 成为 Leader（日志更短但 term 更高），宕机
Term 4: S1 恢复，再次成为 Leader

此时如果 S1 直接提交 entry2：
- entry2 可能被覆盖（因为 S5 在 Term 3 可能有不同的日志）

正确做法：
- S1 在 Term 4 追加一条新日志
- 当新日志被复制到多数派时，entry2 也自然被提交
```

### Q4: 什么是 Pre-Vote？为什么需要它？

**答案**：

Pre-Vote 是 Raft 的一个优化，解决**网络分区恢复后的 Term 爆炸**问题：

```
场景：
1. 节点 A 与集群断开连接
2. A 不断超时、增加 Term、发起选举（Term: 5→6→7→8→...→100）
3. A 重新连接到集群
4. A 发送 RequestVote，其他节点看到 Term=100
5. 整个集群被迫更新到 Term=100，触发重新选举

Pre-Vote 解决方案：
1. A 在真正选举前，先发送 Pre-Vote
2. Pre-Vote 不增加 Term
3. 其他节点检查：A 能否赢得选举？有没有活跃的 Leader？
4. 如果 Pre-Vote 失败，A 不会增加 Term
```

### Q5: 什么是 Check Quorum？

**答案**：

Check Quorum 是 Leader 主动检测自己是否仍有多数派支持的机制，防止**脑裂**：

```
场景：
1. 5 节点集群，S1 是 Leader
2. S1 与 S2 在分区 A，S3、S4、S5 在分区 B
3. 分区 B 选出新 Leader S3
4. 分区 A 的 S1 仍认为自己是 Leader

没有 Check Quorum：
- S1 继续接受客户端请求（但无法提交）
- 客户端可能得到错误的响应

有 Check Quorum：
- S1 发现长时间没有收到多数节点的响应
- S1 主动降级为 Follower
- 客户端请求会被正确拒绝
```

---

## 2. 基础概念面试题

### Q1: 请解释 Raft 的三种角色

**答案**：

```
┌─────────────────────────────────────────────────────────────────────┐
│                         Raft 节点角色                                │
├──────────────────┬──────────────────┬───────────────────────────────┤
│     Follower     │    Candidate     │           Leader              │
│     追随者        │     候选人       │           领导者               │
├──────────────────┼──────────────────┼───────────────────────────────┤
│ • 被动角色        │ • 临时角色       │ • 主动角色                     │
│ • 响应 RPC 请求   │ • 发起选举       │ • 处理所有客户端写请求          │
│ • 不发起请求      │ • 请求其他节点投票│ • 复制日志到 Followers        │
│ • 重定向客户端    │ • 竞选失败则     │ • 定期发送心跳                 │
│   到 Leader      │   变回 Follower  │ • 决定何时提交日志             │
└──────────────────┴──────────────────┴───────────────────────────────┘
```

### Q2: Raft 如何保证数据一致性？

**答案**：

Raft 通过以下机制保证一致性：

1. **强领导者**：所有写操作必须经过 Leader
2. **日志复制**：Leader 将日志复制到多数派后才提交
3. **选举限制**：只有拥有最新日志的节点才能成为 Leader
4. **日志匹配属性**：相同 index 和 term 的日志内容必定相同
5. **状态机安全**：所有节点以相同顺序执行相同的命令

### Q3: 什么是 Term？它的作用是什么？

**答案**：

Term（任期）是 Raft 的逻辑时钟，有以下作用：

1. **检测过期信息**：收到消息时比较 Term，旧的 Term 会被忽略
2. **划分时间**：每个 Term 最多有一个 Leader
3. **解决冲突**：Term 高的节点"更权威"
4. **触发状态转换**：发现更高 Term 时降级为 Follower

```
       Term 1        Term 2        Term 3
    ├────────────┼────────────┼────────────┤
    │ 选举→运行   │  选举失败   │ 选举→运行   │
    │ Leader: S1 │ (无Leader) │ Leader: S3 │
```

### Q4: Raft 和 Paxos 的主要区别是什么？

**答案**：

| 特性 | Raft | Paxos |
|-----|------|-------|
| **可理解性** | 设计目标就是易于理解 | 难以理解和实现 |
| **领导者** | 强领导者模型 | 无明确领导者 |
| **日志** | 连续、有序 | 可能有空洞 |
| **选举** | 明确的选举流程 | 隐式选举 |
| **实现复杂度** | 相对简单 | 复杂 |
| **工程应用** | etcd, TiKV, CockroachDB | Google Chubby (变体) |

---

## 3. 深入原理面试题

### Q1: 详细描述 Raft 的选举流程

**答案**：

```
步骤 1: 触发选举
  - Follower 在 election timeout 内未收到 Leader 心跳
  - 转换为 Candidate

步骤 2: Candidate 行为
  - Term++
  - 投票给自己
  - 重置选举定时器
  - 并行向所有其他节点发送 RequestVote RPC

步骤 3: 处理投票请求
  其他节点收到 RequestVote 后检查：
  - 如果 request.Term < currentTerm → 拒绝
  - 如果已投票给其他人 → 拒绝
  - 如果 candidate 的日志不够新 → 拒绝
  - 否则 → 投票

步骤 4: 选举结果
  - 收到多数票 → 成为 Leader，立即发送心跳
  - 收到更高 Term 的消息 → 变回 Follower
  - 超时 → 重新开始选举
```

### Q2: 解释 Raft 的日志复制流程

**答案**：

```
1. 客户端发送命令到 Leader

2. Leader 处理：
   - 将命令追加到本地日志（未提交）
   - 并行发送 AppendEntries RPC 给所有 Followers

3. Follower 处理：
   - 检查 prevLogIndex 和 prevLogTerm 是否匹配
   - 如果匹配，追加日志，返回成功
   - 如果不匹配，返回失败

4. Leader 处理响应：
   - 如果成功，更新 matchIndex 和 nextIndex
   - 如果失败，减小 nextIndex 重试

5. Leader 检查提交：
   - 如果某条日志被复制到多数派
   - 且该日志的 Term == currentTerm
   - 则提交该日志

6. 提交后：
   - Leader 应用到状态机，响应客户端
   - 下次 AppendEntries 携带新的 commitIndex
   - Followers 收到后也提交并应用
```

### Q3: 如果 Leader 宕机，未提交的日志会怎样？

**答案**：

```
场景分析：

情况 1: 日志只存在于宕机的 Leader
  - 新 Leader 选出（日志更新的节点）
  - 旧日志会被新 Leader 的日志覆盖
  - 这是安全的，因为日志未提交，客户端没收到确认

情况 2: 日志已复制到部分 Followers（但未达多数）
  - 新 Leader 可能有这条日志，可能没有
  - 如果新 Leader 有 → 日志可能被提交
  - 如果新 Leader 没有 → 日志被覆盖

情况 3: 日志已复制到多数 Followers
  - 新 Leader 必定有这条日志（选举限制保证）
  - 日志最终会被提交
```

### Q4: Raft 如何处理网络分区？

**答案**：

```
假设 5 节点集群 [A, B, C, D, E]，A 是 Leader

分区成 [A, B] 和 [C, D, E]：

分区 [A, B] (少数派):
  - A 仍认为自己是 Leader
  - A 可以接收客户端请求
  - 但无法提交（无法获得多数确认）
  - 如果启用 CheckQuorum，A 会降级

分区 [C, D, E] (多数派):
  - 选举超时后发起选举
  - 某节点（如 C）成为新 Leader
  - 可以正常提交新日志

分区恢复后:
  - A 发现更高的 Term，降级为 Follower
  - A 和 B 的未提交日志被 C 的日志覆盖
  - 集群恢复一致
```

---

## 4. 代码实现面试题

### Q1: 为什么 `applier` 在释放锁前更新 `lastApplied`？

**答案**：

```go
// 问题代码：
func (rf *Raft) applier() {
    rf.mu.Lock()
    entries := collectEntries()  // 收集日志
    rf.mu.Unlock()
    
    sendToApplyCh(entries)       // 发送到 channel
    
    rf.mu.Lock()
    rf.lastApplied = newValue    // ❌ 太晚了！
    rf.mu.Unlock()
}

// 问题：
// 1. goroutine A 收集日志 1-10，释放锁
// 2. goroutine B 获得锁，也收集日志 1-10
// 3. 日志被重复发送！

// 正确代码：
func (rf *Raft) applier() {
    rf.mu.Lock()
    entries := collectEntries()
    rf.lastApplied = newValue    // ✅ 释放锁前更新
    rf.mu.Unlock()
    
    sendToApplyCh(entries)
}
```

### Q2: 为什么 RPC 调用需要超时控制？

**答案**：

```go
// 问题代码：
func (e *ClientEnd) Call(method string, args, reply interface{}) bool {
    err := e.client.Call(method, args, reply)  // ❌ 可能永久阻塞
    return err == nil
}

// 问题场景：
// 1. 网络延迟或对方宕机
// 2. 调用永不返回
// 3. goroutine 泄漏，资源耗尽

// 正确代码：
func (e *ClientEnd) Call(method string, args, reply interface{}) bool {
    call := e.client.Go(method, args, reply, nil)
    
    select {
    case <-call.Done:
        return call.Error == nil
    case <-time.After(RPCCallTimeout):  // ✅ 超时控制
        return false
    }
}
```

### Q3: 解释 `broadcastHeartbeat` 中的并发处理

**答案**：

```go
func (rf *Raft) broadcastHeartbeat() {
    for i := range rf.peers {
        if i == rf.me {
            continue
        }
        
        // ❌ 错误：闭包捕获变量 i
        go func() {
            rf.sendLogEntries(i, rf.currentTerm)  // i 可能已经变化
        }()
        
        // ✅ 正确：传递 i 的副本
        go func(server int) {
            rf.sendLogEntries(server, rf.currentTerm)
        }(i)
    }
}

// 原因：
// goroutine 执行时，外层循环可能已经完成
// 如果不传参，所有 goroutine 可能使用相同的 i 值
```

### Q4: 如何保证 `persist()` 的调用时机正确？

**答案**：

Raft 规定：**在响应 RPC 之前，必须先持久化状态**

```go
// RequestVote 处理
func (rf *Raft) RequestVote(args *RequestVoteArgs, reply *RequestVoteReply) {
    rf.mu.Lock()
    defer rf.mu.Unlock()
    
    if shouldGrantVote {
        rf.votedFor = args.CandidateId
        rf.persist()  // ✅ 持久化后再返回
    }
    
    // 函数返回后 RPC 框架发送响应
}

// 为什么重要？
// 假设不持久化：
// 1. 节点 A 投票给 B
// 2. A 返回响应后立即崩溃
// 3. A 重启，忘记投过票
// 4. A 又投给 C
// 5. B 和 C 都获得 A 的票，可能同时当选！
```

---

## 5. 系统设计面试题

### Q1: 如何基于 Raft 实现一个分布式锁服务？

**答案**：

```go
// 锁操作作为命令
type LockOp struct {
    Type     string // "Lock", "Unlock"
    Key      string // 锁的名称
    Owner    string // 锁持有者
    Duration time.Duration // 锁的有效期
}

// 状态机
type LockStateMachine struct {
    locks map[string]*LockInfo
}

type LockInfo struct {
    Owner     string
    ExpiresAt time.Time
}

func (sm *LockStateMachine) Apply(op LockOp) bool {
    switch op.Type {
    case "Lock":
        if existing, ok := sm.locks[op.Key]; ok {
            if time.Now().Before(existing.ExpiresAt) && existing.Owner != op.Owner {
                return false // 锁被占用
            }
        }
        sm.locks[op.Key] = &LockInfo{
            Owner:     op.Owner,
            ExpiresAt: time.Now().Add(op.Duration),
        }
        return true
        
    case "Unlock":
        if existing, ok := sm.locks[op.Key]; ok {
            if existing.Owner == op.Owner {
                delete(sm.locks, op.Key)
                return true
            }
        }
        return false
    }
    return false
}
```

### Q2: Raft 集群应该用多少个节点？

**答案**：

```
推荐配置：

3 节点集群：
  - 容忍 1 个节点故障
  - 最小的生产环境配置
  - 适合：小规模服务，成本敏感场景

5 节点集群：
  - 容忍 2 个节点故障
  - 推荐的生产环境配置
  - 适合：重要服务，需要高可用

7 节点集群：
  - 容忍 3 个节点故障
  - 适合：关键基础设施
  - 注意：延迟会略有增加

为什么是奇数？
  - 偶数节点不会提高容错能力
  - 4 节点和 3 节点都只能容忍 1 故障
  - 6 节点和 5 节点都只能容忍 2 故障
```

### Q3: 如何实现读操作的线性一致性？

**答案**：

```go
// 方案 1: 将读操作也写入日志
func (kv *KVServer) Get(key string) string {
    // 像写操作一样提交
    index, _, _ := kv.rf.Start(GetOp{Key: key})
    // 等待提交
    result := <-kv.waitCh[index]
    return result.Value
}
// 缺点：每次读都需要复制日志，开销大

// 方案 2: ReadIndex（推荐）
func (kv *KVServer) Get(key string) string {
    // 1. 记录当前 commitIndex
    readIndex := kv.rf.GetCommitIndex()
    
    // 2. 发送心跳确认自己仍是 Leader
    if !kv.rf.ConfirmLeadership() {
        return "", ErrNotLeader
    }
    
    // 3. 等待 appliedIndex >= readIndex
    kv.waitUntilApplied(readIndex)
    
    // 4. 读取状态机
    return kv.stateMachine.Get(key)
}

// 方案 3: Lease Read（更高性能）
func (kv *KVServer) Get(key string) string {
    // 如果在 lease 有效期内，直接读
    if kv.rf.HasValidLease() {
        return kv.stateMachine.Get(key)
    }
    // 否则走 ReadIndex
    return kv.readViaReadIndex(key)
}
```

---

## 6. 进阶问题

### Q1: Raft 有哪些已知的局限性？

**答案**：

1. **单点写入瓶颈**
   - 所有写操作必须经过 Leader
   - Leader 可能成为性能瓶颈

2. **地理分布限制**
   - 跨数据中心部署时延迟较高
   - 需要更大的选举超时

3. **成员变更复杂**
   - 动态添加/删除节点需要特殊处理
   - Joint Consensus 或单步变更

4. **不支持优先级选举**
   - 所有节点选举权相同
   - 无法指定"首选 Leader"

### Q2: etcd 的 Raft 实现与这个库有什么不同？

**答案**：

| 特性 | 本库 | etcd/raft |
|-----|------|-----------|
| 复杂度 | 简单，适合学习 | 复杂，生产级 |
| Pre-Vote | ✓ 支持 | ✓ 支持 |
| Leader Transfer | ✗ 不支持 | ✓ 支持 |
| Learner 节点 | ✗ 不支持 | ✓ 支持 |
| ReadIndex | ✗ 不支持 | ✓ 支持 |
| 批量提交 | 基础支持 | 优化的批量处理 |
| 网络层 | 内置 | 可插拔 |

### Q3: 这个库的主要优势是什么？

**答案**：

1. **代码清晰易懂**
   - 约 1500 行核心代码
   - 良好的注释和结构
   - 适合学习 Raft 原理

2. **生产级特性**
   - Pre-Vote 防止分区恢复问题
   - Check Quorum 防止脑裂
   - RPC 超时控制
   - CRC32 数据校验

3. **易于集成**
   - 简洁的 API
   - 清晰的状态机接口
   - 最小依赖

4. **可扩展性**
   - 可配置的超时参数
   - 可替换的持久化层
   - 监控指标支持

### Q4: 生产环境部署有哪些注意事项？

**答案**：

```
1. 存储
   - 使用 SSD，特别是日志存储
   - 独立磁盘避免 IO 竞争
   - 考虑使用 WAL (Write-Ahead Log)

2. 网络
   - 节点间延迟尽量小（同机房）
   - 预留足够带宽（考虑快照传输）
   - 配置合适的 RPC 超时

3. 监控
   - 选举次数
   - 日志复制延迟
   - 节点健康状态
   - 磁盘使用率

4. 运维
   - 平滑的滚动升级流程
   - 备份和恢复策略
   - 节点替换流程
   
5. 安全
   - TLS 加密通信
   - 认证授权
   - 审计日志
```

---

## 学习资源推荐

### 入门级

- 📺 [Raft 作者讲解视频](https://www.youtube.com/watch?v=YbZ3zDzDnrw)
- 🎮 [Raft 可视化演示](https://raft.github.io/)
- 📄 [Raft 论文（简化版）](https://raft.github.io/raft.pdf)

### 进阶级

- 📚 [MIT 6.824 分布式系统课程](https://pdos.csail.mit.edu/6.824/)
- 📄 [Raft 博士论文](https://web.stanford.edu/~ouster/cgi-bin/papers/OngaroPhD.pdf)
- 💻 [etcd/raft 源码](https://github.com/etcd-io/raft)

### 实践级

- 🔧 [TiKV Raft 实践](https://pingcap.com/blog/)
- 📊 [CockroachDB Raft 优化](https://www.cockroachlabs.com/blog/)

---

## 面试准备建议

1. **理解原理**：能清晰讲解选举、日志复制、安全性
2. **动手实践**：自己实现或深入阅读一个 Raft 实现
3. **关注细节**：锁的使用、并发处理、边界条件
4. **系统思考**：如何基于 Raft 构建实际系统
5. **了解局限**：Raft 不是银弹，知道何时使用、何时不用

---

返回目录：[README](./README.md)
