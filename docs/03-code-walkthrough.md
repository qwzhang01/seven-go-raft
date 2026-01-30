# 代码详解：逐文件解析 Raft 实现

> 🎯 本文档逐一解析每个源文件的作用和核心代码，帮助你理解整个库的实现细节。

## 目录

1. [项目结构总览](#1-项目结构总览)
2. [types.go - 类型定义](#2-typesgo---类型定义)
3. [raft.go - 主入口](#3-raftgo---主入口)
4. [election.go - 选举机制](#4-electiongo---选举机制)
5. [log.go - 日志管理](#5-loggo---日志管理)
6. [rpc.go - RPC 客户端](#6-rpcgo---rpc-客户端)
7. [rpc_handlers.go - RPC 处理器](#7-rpc_handlersgo---rpc-处理器)
8. [persister.go - 持久化](#8-persistergo---持久化)
9. [模块交互图](#9-模块交互图)

---

## 1. 项目结构总览

```
raft/
├── types.go          # 📦 核心数据类型和配置
│   └── NodeState, LogEntry, ApplyMsg, Config, Raft, RaftMetrics
│
├── raft.go           # 🚀 初始化和生命周期管理
│   └── Make(), Kill(), killed()
│
├── election.go       # 🗳️ 领导者选举
│   └── startElection(), becomeLeader(), becomeFollower()
│   └── startPreVote(), quorumCheckHandler()
│   └── broadcastHeartbeat(), sendLogEntries()
│
├── log.go            # 📝 日志管理
│   └── Start(), applier(), Snapshot()
│   └── getLastLogIndex(), appendLogEntry()
│
├── rpc.go            # 📡 RPC 客户端基础设施
│   └── ClientEnd, RaftRPCServer
│
├── rpc_handlers.go   # 📨 RPC 请求处理器
│   └── RequestVote(), AppendEntries(), InstallSnapshot()
│
├── persister.go      # 💾 状态持久化
│   └── persist(), readPersist(), Persister
│
└── util.go           # 🔧 工具函数
    └── DPrintf(), min(), max()
```

---

## 2. types.go - 类型定义

这是整个库的"词汇表"，定义了所有核心数据结构。

### 2.1 节点状态

```go
// 三种角色的枚举
type NodeState int

const (
    Follower  NodeState = iota  // 0 - 追随者
    Candidate                    // 1 - 候选人
    Leader                       // 2 - 领导者
)
```

**状态转换图**：

```
                     ┌──────────────┐
                     │   Follower   │ ← 初始状态
                     └──────┬───────┘
                            │ 超时未收到心跳
                            ↓
                     ┌──────────────┐
    ┌────────────────│  Candidate   │←──────────────┐
    │ 发现更高 Term  └──────┬───────┘  选举超时      │
    │                       │                       │
    │              获得多数票│                       │
    ↓                       ↓                       │
┌──────────────┐     ┌──────────────┐               │
│   Follower   │←────│    Leader    │               │
└──────────────┘     └──────────────┘               │
                            │ 发现更高 Term         │
                            └───────────────────────┘
```

### 2.2 日志条目

```go
type LogEntry struct {
    Term    int         // 创建这条日志时的任期
    Index   int         // 日志位置（从 1 开始）
    Command interface{} // 要执行的命令（任意类型）
}
```

**示例**：

```
日志数组: [
    {Term: 1, Index: 1, Command: "SET x 1"},
    {Term: 1, Index: 2, Command: "SET y 2"},
    {Term: 2, Index: 3, Command: "SET x 3"},
]
```

### 2.3 应用消息

```go
type ApplyMsg struct {
    // 普通命令
    CommandValid bool        // true 表示这是一个命令
    Command      interface{} // 要应用的命令
    CommandIndex int         // 命令在日志中的索引
    CommandTerm  int         // 命令的任期

    // 快照
    SnapshotValid bool   // true 表示这是快照
    Snapshot      []byte // 快照数据
    SnapshotTerm  int    // 快照包含的最后一条日志的任期
    SnapshotIndex int    // 快照包含的最后一条日志的索引
}
```

**用途**：Raft 通过 `applyCh` 将已提交的日志发送给上层应用（状态机）。

### 2.4 配置

```go
type Config struct {
    ElectionTimeoutMin      time.Duration // 选举超时下限（默认 150ms）
    ElectionTimeoutMax      time.Duration // 选举超时上限（默认 300ms）
    HeartbeatInterval       time.Duration // 心跳间隔（默认 50ms）
    MaxLogEntriesPerRequest int           // 每次 RPC 最多发送的日志数
    PreVote                 bool          // 是否启用 Pre-Vote（默认 true）
    CheckQuorum             bool          // 是否启用 Check Quorum（默认 true）
}
```

**生产级特性解释**：

| 特性 | 作用 | 场景 |
|-----|------|------|
| PreVote | 防止网络分区恢复后的 Term 爆炸 | 节点短暂断网后重连 |
| CheckQuorum | Leader 主动检测自己是否仍有多数支持 | 防止脑裂 |

### 2.5 Raft 主结构体

```go
type Raft struct {
    // ====== 同步原语 ======
    mu        sync.RWMutex  // 保护共享状态的读写锁
    applyCond *sync.Cond    // 用于唤醒 applier 的条件变量

    // ====== 集群信息 ======
    peers     []*ClientEnd  // 所有节点的 RPC 客户端
    me        int           // 自己在 peers 中的索引

    // ====== 持久化状态（需要保存到磁盘）======
    currentTerm int        // 当前任期
    votedFor    int        // 投票给谁（-1 表示未投票）
    log         []LogEntry // 日志数组

    // ====== 易失性状态 ======
    commitIndex int        // 已知已提交的最高日志索引
    lastApplied int        // 已应用到状态机的最高日志索引

    // ====== Leader 专用状态 ======
    nextIndex  []int       // 下一条要发给每个节点的日志索引
    matchIndex []int       // 每个节点已确认复制的最高日志索引

    // ====== 其他状态 ======
    state          NodeState     // 当前角色
    leaderId       int           // 当前 Leader 的 ID
    electionTimer  *time.Timer   // 选举定时器
    heartbeatTimer *time.Timer   // 心跳定时器（Leader 专用）
    
    // ====== 快照相关 ======
    snapshotIndex  int           // 快照包含的最后日志索引
    snapshotTerm   int           // 快照包含的最后日志任期
}
```

---

## 3. raft.go - 主入口

### 3.1 创建 Raft 实例

```go
func Make(peers []*ClientEnd, me int, persister *Persister, applyCh chan ApplyMsg) *Raft {
    return MakeWithConfig(peers, me, persister, applyCh, DefaultConfig())
}

func MakeWithConfig(peers []*ClientEnd, me int, persister *Persister, 
                    applyCh chan ApplyMsg, config Config) *Raft {
    // 1. 输入验证
    if len(peers) == 0 {
        panic("raft: peers cannot be nil or empty")
    }
    
    // 2. 配置修正
    config = config.WithSafeDefaults()
    
    // 3. 初始化 Raft 结构体
    rf := &Raft{
        peers:       peers,
        me:          me,
        state:       Follower,  // 初始状态是 Follower
        currentTerm: 0,
        votedFor:    -1,        // -1 表示未投票
        log:         make([]LogEntry, 0),
        // ... 其他初始化
    }
    
    // 4. 恢复持久化状态
    rf.readPersist(persister.ReadRaftState())
    
    // 5. 启动后台 goroutine
    go rf.applier()  // 应用已提交的日志
    
    // 6. 启动选举定时器
    rf.startElectionTimer()
    
    return rf
}
```

**启动流程图**：

```
Make() 被调用
      │
      ├─→ 验证参数
      │
      ├─→ 初始化结构体
      │      └─→ state = Follower
      │      └─→ votedFor = -1
      │      └─→ log = []
      │
      ├─→ 恢复持久化状态
      │      └─→ readPersist()
      │
      ├─→ 启动 applier goroutine
      │      └─→ go rf.applier()
      │
      └─→ 启动选举定时器
             └─→ startElectionTimer()
```

### 3.2 关闭 Raft 实例

```go
func (rf *Raft) Kill() {
    atomic.StoreInt32(&rf.dead, 1)  // 原子设置死亡标志
    
    rf.mu.Lock()
    // 停止所有定时器
    rf.stopElectionTimer()
    if rf.heartbeatTimer != nil {
        rf.heartbeatTimer.Stop()
    }
    if rf.quorumCheckTimer != nil {
        rf.quorumCheckTimer.Stop()
    }
    rf.applyCond.Broadcast()  // 唤醒 applier 让它退出
    rf.mu.Unlock()
    
    // 关闭所有 RPC 连接
    for _, peer := range rf.peers {
        if peer != nil {
            peer.Close()
        }
    }
}
```

---

## 4. election.go - 选举机制

### 4.1 选举定时器

```go
// 随机选举超时，避免多节点同时选举
func (rf *Raft) randomElectionTimeout() time.Duration {
    minMs := int64(rf.config.ElectionTimeoutMin / time.Millisecond)  // 150
    maxMs := int64(rf.config.ElectionTimeoutMax / time.Millisecond)  // 300
    return time.Duration(minMs + safeRandInt63n(maxMs-minMs)) * time.Millisecond
}

// 选举超时处理
func (rf *Raft) electionTimeoutHandler() {
    rf.mu.Lock()
    defer rf.mu.Unlock()
    
    if rf.killed() || rf.state == Leader {
        return  // 已停止或已是 Leader，忽略
    }
    
    // 启动选举（根据配置决定是否使用 Pre-Vote）
    if rf.config.PreVote {
        rf.startPreVote()
    } else {
        rf.startElection()
    }
}
```

### 4.2 Pre-Vote 机制

Pre-Vote 是一个优化，防止网络分区恢复后的 Term 爆炸问题：

```go
func (rf *Raft) startPreVote() {
    // 注意：不增加 Term！只是"试探"
    proposedTerm := rf.currentTerm + 1
    
    // 准备 Pre-Vote 参数
    args := &RequestVoteArgs{
        Term:        proposedTerm,
        CandidateId: rf.me,
        PreVote:     true,  // 标记为 Pre-Vote
    }
    
    preVotesReceived := 1  // 给自己投票
    
    // 向所有其他节点发送 Pre-Vote 请求
    for i := range rf.peers {
        if i == rf.me {
            continue
        }
        
        go func(server int) {
            reply := &RequestVoteReply{}
            ok := rf.sendRequestVote(server, args, reply)
            
            if ok && reply.VoteGranted {
                // 收到足够多的 Pre-Vote，才开始真正选举
                if preVotesReceived >= majority {
                    rf.startElection()  // 真正的选举
                }
            }
        }(i)
    }
}
```

**Pre-Vote 的作用**：

```
场景：网络分区恢复

不使用 Pre-Vote：
  节点 A（分区中）: Term 一直增加到 100
  分区恢复后: A 发起选举，强制所有节点 Term 变成 100
  问题: Term 突然跳跃，可能导致不必要的选举

使用 Pre-Vote：
  节点 A（分区中）: Term 保持不变
  分区恢复后: A 发起 Pre-Vote，其他节点发现 A 的日志太旧
  结果: A 的 Pre-Vote 被拒绝，不会影响集群
```

### 4.3 正式选举

```go
func (rf *Raft) startElection() {
    // 1. 转换为 Candidate
    rf.state = Candidate
    rf.currentTerm++         // 增加任期
    rf.votedFor = rf.me      // 给自己投票
    rf.persist()             // 持久化
    
    // 2. 准备请求参数
    args := &RequestVoteArgs{
        Term:         rf.currentTerm,
        CandidateId:  rf.me,
        LastLogIndex: rf.getLastLogIndex(),
        LastLogTerm:  rf.getLastLogTerm(),
    }
    
    // 3. 并行发送投票请求
    votesReceived := 1  // 自己的一票
    
    for i := range rf.peers {
        if i == rf.me {
            continue
        }
        
        go func(server int) {
            reply := &RequestVoteReply{}
            ok := rf.sendRequestVote(server, args, reply)
            
            if !ok {
                return
            }
            
            rf.mu.Lock()
            defer rf.mu.Unlock()
            
            // 检查是否仍在同一选举中
            if rf.state != Candidate || rf.currentTerm != args.Term {
                return
            }
            
            // 发现更高 Term，变成 Follower
            if reply.Term > rf.currentTerm {
                rf.becomeFollower(reply.Term)
                return
            }
            
            if reply.VoteGranted {
                votesReceived++
                if votesReceived > len(rf.peers)/2 {
                    rf.becomeLeader()  // 赢得选举！
                }
            }
        }(i)
    }
}
```

### 4.4 成为 Leader

```go
func (rf *Raft) becomeLeader() {
    if rf.state != Candidate {
        return  // 状态已经改变，忽略
    }
    
    rf.state = Leader
    rf.leaderId = rf.me
    
    // 初始化 Leader 状态
    lastLogIndex := rf.getLastLogIndex()
    for i := range rf.peers {
        rf.nextIndex[i] = lastLogIndex + 1  // 下一条要发的日志
        rf.matchIndex[i] = 0                 // 已确认复制的日志
    }
    
    // 立即发送心跳，宣布自己是 Leader
    rf.broadcastHeartbeat()
    
    // 启动心跳定时器
    rf.startHeartbeatTimer()
    
    // 启动 Quorum 检查（如果启用）
    if rf.config.CheckQuorum {
        rf.startQuorumCheckTimer()
    }
}
```

### 4.5 心跳和日志复制

```go
func (rf *Raft) broadcastHeartbeat() {
    for i := range rf.peers {
        if i == rf.me {
            continue
        }
        go rf.sendLogEntries(i, rf.currentTerm)
    }
}

func (rf *Raft) sendLogEntries(server int, term int) {
    rf.mu.Lock()
    
    // 判断是否需要发送快照
    if rf.nextIndex[server] <= rf.snapshotIndex {
        rf.sendSnapshotToPeer(server, term)
        rf.mu.Unlock()
        return
    }
    
    // 构建 AppendEntries 参数
    prevLogIndex := rf.nextIndex[server] - 1
    entries := rf.log[rf.toLogIndex(rf.nextIndex[server]):]
    
    args := &AppendEntriesArgs{
        Term:         term,
        LeaderId:     rf.me,
        PrevLogIndex: prevLogIndex,
        PrevLogTerm:  rf.getLogTerm(prevLogIndex),
        Entries:      entries,
        LeaderCommit: rf.commitIndex,
    }
    rf.mu.Unlock()
    
    // 发送 RPC
    reply := &AppendEntriesReply{}
    ok := rf.sendAppendEntries(server, args, reply)
    
    // 处理响应...
}
```

---

## 5. log.go - 日志管理

### 5.1 日志索引转换

由于快照会删除部分日志，需要在"Raft 索引"和"切片索引"之间转换：

```go
// Raft 索引 → 切片索引
func (rf *Raft) toLogIndex(raftIndex int) int {
    return raftIndex - rf.snapshotIndex - 1
}

// 切片索引 → Raft 索引
func (rf *Raft) toRaftIndex(logIndex int) int {
    return logIndex + rf.snapshotIndex + 1
}
```

**示例**：

```
快照前:
  rf.log = [(1,1), (2,1), (3,2), (4,2), (5,3)]
  snapshotIndex = 0
  
  Raft索引 1 → 切片索引 0
  Raft索引 5 → 切片索引 4

快照后（在 index=3 处）:
  rf.log = [(4,2), (5,3)]
  snapshotIndex = 3
  
  Raft索引 4 → 切片索引 0  (4 - 3 - 1 = 0)
  Raft索引 5 → 切片索引 1  (5 - 3 - 1 = 1)
```

### 5.2 提交命令（Start）

```go
func (rf *Raft) Start(command interface{}) (int, int, bool) {
    rf.mu.Lock()
    defer rf.mu.Unlock()
    
    // 只有 Leader 能接受命令
    if rf.state != Leader {
        return -1, rf.currentTerm, false
    }
    
    // 追加到本地日志
    index := rf.appendLogEntry(command)
    rf.matchIndex[rf.me] = index
    
    // 触发复制
    go func() {
        rf.mu.Lock()
        if rf.state == Leader {
            rf.broadcastHeartbeat()
        }
        rf.mu.Unlock()
    }()
    
    return index, rf.currentTerm, true
}
```

### 5.3 应用日志（Applier）

这是一个后台 goroutine，负责将已提交的日志应用到状态机：

```go
func (rf *Raft) applier() {
    for !rf.killed() {
        rf.mu.Lock()
        
        // 等待有新日志可以应用
        for rf.lastApplied >= rf.commitIndex && !rf.killed() {
            rf.applyCond.Wait()  // 释放锁并等待
        }
        
        if rf.killed() {
            rf.mu.Unlock()
            return
        }
        
        // 收集要应用的日志
        entries := make([]LogEntry, 0)
        for i := rf.lastApplied + 1; i <= rf.commitIndex; i++ {
            entry := rf.getLogEntry(i)
            if entry != nil {
                entries = append(entries, *entry)
            }
        }
        
        // 更新 lastApplied（在释放锁前！）
        rf.lastApplied = rf.commitIndex
        rf.mu.Unlock()
        
        // 释放锁后，发送到 applyCh
        for _, entry := range entries {
            rf.applyCh <- ApplyMsg{
                CommandValid: true,
                Command:      entry.Command,
                CommandIndex: entry.Index,
                CommandTerm:  entry.Term,
            }
        }
    }
}
```

**为什么在释放锁前更新 lastApplied？**

```
问题场景：
1. goroutine A: lastApplied = 5, commitIndex = 10
2. A 收集日志 6-10，释放锁
3. goroutine B: 获得锁，发现 lastApplied=5, commitIndex=10
4. B 也收集日志 6-10
5. 结果：日志 6-10 被重复发送到 applyCh！

解决：在释放锁前更新 lastApplied
```

### 5.4 创建快照

```go
func (rf *Raft) Snapshot(index int, snapshot []byte) {
    rf.mu.Lock()
    defer rf.mu.Unlock()
    
    // 验证：不能快照未提交的日志
    if index > rf.commitIndex {
        return
    }
    
    // 验证：不能重复快照
    if index <= rf.snapshotIndex {
        return
    }
    
    // 获取快照点的 term
    snapshotTerm := rf.getLogTerm(index)
    
    // 丢弃已快照的日志
    newLogStart := rf.toLogIndex(index) + 1
    if newLogStart < len(rf.log) {
        rf.log = rf.log[newLogStart:]
    } else {
        rf.log = make([]LogEntry, 0)
    }
    
    // 更新快照元数据
    rf.snapshotIndex = index
    rf.snapshotTerm = snapshotTerm
    
    // 持久化
    rf.persistWithSnapshot(snapshot)
}
```

---

## 6. rpc.go - RPC 客户端

### 6.1 ClientEnd

封装 RPC 客户端，提供超时和自动重连：

```go
type ClientEnd struct {
    addr   string      // 服务器地址
    client *rpc.Client // RPC 客户端
    mu     sync.Mutex  // 保护 client
    closed bool        // 是否已关闭
}

func (e *ClientEnd) Call(svcMeth string, args interface{}, reply interface{}) bool {
    e.mu.Lock()
    
    // 检查是否已关闭
    if e.closed {
        e.mu.Unlock()
        return false
    }
    
    // 懒连接
    if e.client == nil {
        conn, err := net.DialTimeout("tcp", e.addr, RPCDialTimeout)
        if err != nil {
            e.mu.Unlock()
            return false
        }
        e.client = rpc.NewClient(conn)
    }
    
    client := e.client
    e.mu.Unlock()
    
    // 异步调用 + 超时
    call := client.Go(svcMeth, args, reply, nil)
    
    select {
    case <-call.Done:
        if call.Error != nil {
            // 连接可能断了，下次重连
            e.mu.Lock()
            if e.client == client {
                e.client.Close()
                e.client = nil
            }
            e.mu.Unlock()
            return false
        }
        return true
        
    case <-time.After(RPCCallTimeout):
        // 超时
        e.mu.Lock()
        if e.client == client {
            e.client.Close()
            e.client = nil
        }
        e.mu.Unlock()
        return false
    }
}
```

### 6.2 RaftRPCServer

暴露 Raft 的 RPC 方法：

```go
type RaftRPCServer struct {
    rf *Raft
}

func (s *RaftRPCServer) RequestVote(args *RequestVoteArgs, reply *RequestVoteReply) error {
    s.rf.RequestVote(args, reply)
    return nil
}

func (s *RaftRPCServer) AppendEntries(args *AppendEntriesArgs, reply *AppendEntriesReply) error {
    s.rf.AppendEntries(args, reply)
    return nil
}

func (s *RaftRPCServer) InstallSnapshot(args *InstallSnapshotArgs, reply *InstallSnapshotReply) error {
    s.rf.InstallSnapshot(args, reply)
    return nil
}
```

---

## 7. rpc_handlers.go - RPC 处理器

### 7.1 RequestVote 处理

```go
func (rf *Raft) RequestVote(args *RequestVoteArgs, reply *RequestVoteReply) {
    rf.mu.Lock()
    defer rf.mu.Unlock()
    
    reply.Term = rf.currentTerm
    reply.VoteGranted = false
    
    // Pre-Vote 处理
    if args.PreVote {
        // 检查是否最近收到过 Leader 心跳
        if rf.state == Follower && rf.leaderId != -1 {
            if time.Since(rf.lastHeartbeat) < rf.config.ElectionTimeoutMin {
                return  // 拒绝：有活跃的 Leader
            }
        }
        
        // 检查日志是否至少和自己一样新
        lastLogIndex, lastLogTerm := rf.getLastLogIndexAndTerm()
        logOk := args.LastLogTerm > lastLogTerm ||
            (args.LastLogTerm == lastLogTerm && args.LastLogIndex >= lastLogIndex)
        
        if args.Term >= rf.currentTerm && logOk {
            reply.VoteGranted = true
        }
        return
    }
    
    // 正常投票处理
    
    // 规则 1：如果 term < currentTerm，拒绝
    if args.Term < rf.currentTerm {
        return
    }
    
    // 规则 2：如果 term > currentTerm，更新 term 并变成 Follower
    if args.Term > rf.currentTerm {
        rf.becomeFollower(args.Term)
    }
    
    // 规则 3：检查是否已投票
    if rf.votedFor != -1 && rf.votedFor != args.CandidateId {
        return  // 已投给别人
    }
    
    // 规则 4：检查日志是否至少和自己一样新
    lastLogIndex, lastLogTerm := rf.getLastLogIndexAndTerm()
    logOk := args.LastLogTerm > lastLogTerm ||
        (args.LastLogTerm == lastLogTerm && args.LastLogIndex >= lastLogIndex)
    
    if logOk {
        reply.VoteGranted = true
        rf.votedFor = args.CandidateId
        rf.persist()
        rf.resetElectionTimer()
    }
}
```

### 7.2 AppendEntries 处理

```go
func (rf *Raft) AppendEntries(args *AppendEntriesArgs, reply *AppendEntriesReply) {
    rf.mu.Lock()
    defer rf.mu.Unlock()
    
    reply.Term = rf.currentTerm
    reply.Success = false
    
    // 规则 1：term < currentTerm，拒绝
    if args.Term < rf.currentTerm {
        return
    }
    
    // 收到有效的 AppendEntries，重置选举定时器
    rf.resetElectionTimer()
    rf.lastHeartbeat = time.Now()
    
    // 更新 term
    if args.Term > rf.currentTerm {
        rf.becomeFollower(args.Term)
    } else if rf.state == Candidate {
        rf.state = Follower
    }
    
    rf.leaderId = args.LeaderId
    
    // 规则 2：日志一致性检查
    if args.PrevLogIndex > rf.getLastLogIndex() {
        reply.ConflictIndex = rf.getLastLogIndex() + 1
        return  // 日志太短
    }
    
    // 检查 prevLogIndex 处的 term 是否匹配
    if args.PrevLogIndex > rf.snapshotIndex {
        prevLogTerm := rf.getLogTerm(args.PrevLogIndex)
        if prevLogTerm != args.PrevLogTerm {
            // 冲突：返回冲突信息用于快速回退
            reply.ConflictTerm = prevLogTerm
            // 找到冲突 term 的第一个索引
            for i := args.PrevLogIndex; i > rf.snapshotIndex; i-- {
                if rf.getLogTerm(i-1) != prevLogTerm {
                    reply.ConflictIndex = i
                    break
                }
            }
            return
        }
    }
    
    // 规则 3 & 4：追加日志（处理冲突和新条目）
    for i, entry := range args.Entries {
        entryIndex := args.PrevLogIndex + 1 + i
        logIndex := rf.toLogIndex(entryIndex)
        
        if logIndex < len(rf.log) {
            if rf.log[logIndex].Term != entry.Term {
                // 冲突，删除从这里开始的所有日志
                rf.log = rf.log[:logIndex]
                rf.log = append(rf.log, entry)
            }
        } else {
            rf.log = append(rf.log, entry)
        }
    }
    
    // 规则 5：更新 commitIndex
    if args.LeaderCommit > rf.commitIndex {
        lastNewIndex := args.PrevLogIndex + len(args.Entries)
        rf.commitIndex = min(args.LeaderCommit, lastNewIndex)
        rf.applyCond.Signal()  // 唤醒 applier
    }
    
    rf.persist()
    reply.Success = true
}
```

### 7.3 InstallSnapshot 处理

```go
func (rf *Raft) InstallSnapshot(args *InstallSnapshotArgs, reply *InstallSnapshotReply) {
    rf.mu.Lock()
    defer rf.mu.Unlock()
    
    reply.Term = rf.currentTerm
    
    if args.Term < rf.currentTerm {
        return
    }
    
    if args.Term > rf.currentTerm {
        rf.becomeFollower(args.Term)
    }
    
    rf.resetElectionTimer()
    rf.leaderId = args.LeaderId
    
    // 检查是否是更新的快照
    if args.LastIncludedIndex <= rf.snapshotIndex {
        return  // 旧快照，忽略
    }
    
    // 丢弃快照覆盖的日志
    if args.LastIncludedIndex < rf.getLastLogIndex() &&
        rf.getLogTerm(args.LastIncludedIndex) == args.LastIncludedTerm {
        rf.log = rf.log[rf.toLogIndex(args.LastIncludedIndex)+1:]
    } else {
        rf.log = make([]LogEntry, 0)
    }
    
    // 更新快照元数据
    rf.snapshotIndex = args.LastIncludedIndex
    rf.snapshotTerm = args.LastIncludedTerm
    
    // 更新 commitIndex 和 lastApplied
    if rf.commitIndex < args.LastIncludedIndex {
        rf.commitIndex = args.LastIncludedIndex
    }
    if rf.lastApplied < args.LastIncludedIndex {
        rf.lastApplied = args.LastIncludedIndex
    }
    
    // 持久化
    rf.persistWithSnapshot(args.Data)
    
    // 发送快照给状态机
    rf.applyCh <- ApplyMsg{
        SnapshotValid: true,
        Snapshot:      args.Data,
        SnapshotTerm:  args.LastIncludedTerm,
        SnapshotIndex: args.LastIncludedIndex,
    }
}
```

---

## 8. persister.go - 持久化

### 8.1 持久化结构

```go
type PersistentState struct {
    CurrentTerm   int        // 当前任期
    VotedFor      int        // 投票给谁
    Log           []LogEntry // 日志
    SnapshotIndex int        // 快照索引
    SnapshotTerm  int        // 快照任期
    Checksum      uint32     // CRC32 校验和
}
```

### 8.2 编码和解码

```go
func (rf *Raft) encodeState() ([]byte, error) {
    w := new(bytes.Buffer)
    e := gob.NewEncoder(w)
    
    state := PersistentState{
        CurrentTerm:   rf.currentTerm,
        VotedFor:      rf.votedFor,
        Log:           rf.log,
        SnapshotIndex: rf.snapshotIndex,
        SnapshotTerm:  rf.snapshotTerm,
    }
    
    // 计算校验和
    checksumData := new(bytes.Buffer)
    gob.NewEncoder(checksumData).Encode(state)
    state.Checksum = crc32.ChecksumIEEE(checksumData.Bytes())
    
    if err := e.Encode(state); err != nil {
        return nil, err
    }
    
    return w.Bytes(), nil
}

func (rf *Raft) readPersist(data []byte) {
    if len(data) < 1 {
        return
    }
    
    r := bytes.NewBuffer(data)
    d := gob.NewDecoder(r)
    
    var state PersistentState
    if err := d.Decode(&state); err != nil {
        return
    }
    
    // 验证校验和
    savedChecksum := state.Checksum
    state.Checksum = 0
    checksumData := new(bytes.Buffer)
    gob.NewEncoder(checksumData).Encode(state)
    computedChecksum := crc32.ChecksumIEEE(checksumData.Bytes())
    
    if savedChecksum != 0 && savedChecksum != computedChecksum {
        DPrintf("[%d] WARNING: Checksum mismatch! Data may be corrupted.", rf.me)
    }
    
    // 恢复状态
    rf.currentTerm = state.CurrentTerm
    rf.votedFor = state.VotedFor
    rf.log = state.Log
    rf.snapshotIndex = state.SnapshotIndex
    rf.snapshotTerm = state.SnapshotTerm
}
```

---

## 9. 模块交互图

### 9.1 整体架构

```
┌────────────────────────────────────────────────────────────────────┐
│                         客户端应用                                  │
│                    (例如：KVStore)                                 │
└─────────────────────────────┬──────────────────────────────────────┘
                              │ Start(command) / applyCh
                              ↓
┌────────────────────────────────────────────────────────────────────┐
│                         Raft 层                                    │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────────────────┐  │
│  │  raft.go     │  │  election.go │  │     log.go               │  │
│  │  初始化       │  │  选举        │  │     日志管理              │  │
│  │  生命周期     │  │  心跳        │  │     applier              │  │
│  └──────────────┘  └──────────────┘  └──────────────────────────┘  │
│  ┌──────────────────────────────────────────────────────────────┐  │
│  │                    rpc_handlers.go                           │  │
│  │              RequestVote / AppendEntries / InstallSnapshot   │  │
│  └──────────────────────────────────────────────────────────────┘  │
│  ┌──────────────────────┐  ┌────────────────────────────────────┐  │
│  │  persister.go        │  │  rpc.go                            │  │
│  │  持久化              │  │  RPC 客户端                         │  │
│  └──────────────────────┘  └────────────────────────────────────┘  │
└────────────────────────────────────────────────────────────────────┘
                              │
                    TCP/RPC 网络通信
                              │
                              ↓
┌────────────────────────────────────────────────────────────────────┐
│                      其他 Raft 节点                                 │
└────────────────────────────────────────────────────────────────────┘
```

### 9.2 写操作数据流

```
1. 客户端调用 Start(command)
       │
       ↓
2. Leader 追加到本地日志 (log.go)
       │
       ↓
3. broadcastHeartbeat() (election.go)
       │
       ↓
4. sendLogEntries() 发送 AppendEntries RPC (election.go)
       │
       ↓
5. 其他节点 AppendEntries() 处理请求 (rpc_handlers.go)
       │
       ↓
6. Leader 收到多数确认，更新 commitIndex (election.go)
       │
       ↓
7. advanceCommitIndex() 唤醒 applier (election.go)
       │
       ↓
8. applier() 发送到 applyCh (log.go)
       │
       ↓
9. 客户端应用收到已提交的命令
```

### 9.3 选举数据流

```
1. 选举定时器超时 (election.go)
       │
       ↓
2. startPreVote() / startElection() (election.go)
       │
       ↓
3. 发送 RequestVote RPC (election.go)
       │
       ↓
4. 其他节点 RequestVote() 处理投票请求 (rpc_handlers.go)
       │
       ↓
5. 收集投票结果 (election.go)
       │
       ↓
6. 获得多数票 → becomeLeader() (election.go)
       │
       ↓
7. 立即发送心跳 broadcastHeartbeat() (election.go)
```

---

下一章：[快速入门指南](./04-quickstart.md)
