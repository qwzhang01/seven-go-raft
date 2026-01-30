# 快速入门指南

> 🎯 本文档教你如何在自己的项目中使用这个 Raft 库，包含完整的代码示例。

## 目录

1. [安装](#1-安装)
2. [5 分钟上手](#2-5-分钟上手)
3. [构建一个分布式 KV 存储](#3-构建一个分布式-kv-存储)
4. [运行集群](#4-运行集群)
5. [生产环境配置](#5-生产环境配置)
6. [常见问题排查](#6-常见问题排查)

---

## 1. 安装

### 1.1 Go 环境要求

- Go 1.18 或更高版本
- 支持 Go Modules

### 1.2 安装库

```bash
# 方式 1：作为依赖引入
go get github.com/raft-go/raft

# 方式 2：克隆源码
git clone https://github.com/raft-go/raft.git
cd raft
go mod download
```

### 1.3 验证安装

```bash
# 运行测试
go test -v ./raft/...
```

---

## 2. 5 分钟上手

### 2.1 最小示例

```go
package main

import (
    "fmt"
    "time"
    "github.com/raft-go/raft/raft"
)

func main() {
    // 1. 创建 3 个节点的 peer 列表
    peers := []*raft.ClientEnd{
        raft.NewClientEnd("localhost:8000"),
        raft.NewClientEnd("localhost:8001"),
        raft.NewClientEnd("localhost:8002"),
    }

    // 2. 创建持久化存储
    persister := raft.NewPersister()

    // 3. 创建应用通道（接收已提交的命令）
    applyCh := make(chan raft.ApplyMsg, 100)

    // 4. 创建 Raft 节点（假设这是节点 0）
    rf := raft.Make(peers, 0, persister, applyCh)
    defer rf.Kill()

    // 5. 启动一个 goroutine 处理已提交的命令
    go func() {
        for msg := range applyCh {
            if msg.CommandValid {
                fmt.Printf("Applied command: %v at index %d\n", 
                    msg.Command, msg.CommandIndex)
            }
        }
    }()

    // 6. 等待成为 Leader
    for {
        term, isLeader := rf.GetState()
        if isLeader {
            fmt.Printf("I am the leader! Term: %d\n", term)
            break
        }
        time.Sleep(100 * time.Millisecond)
    }

    // 7. 提交一个命令
    index, term, ok := rf.Start("Hello, Raft!")
    if ok {
        fmt.Printf("Command submitted at index %d, term %d\n", index, term)
    }

    // 等待命令被应用
    time.Sleep(time.Second)
}
```

### 2.2 核心 API

| 方法 | 说明 | 返回值 |
|-----|------|-------|
| `Make(peers, me, persister, applyCh)` | 创建 Raft 节点 | `*Raft` |
| `Start(command)` | 提交命令（仅 Leader） | `(index, term, isLeader)` |
| `GetState()` | 获取当前状态 | `(term, isLeader)` |
| `GetLeaderId()` | 获取 Leader ID | `int` (-1 表示未知) |
| `Snapshot(index, data)` | 创建快照 | 无 |
| `Kill()` | 关闭节点 | 无 |

---

## 3. 构建一个分布式 KV 存储

让我们构建一个完整的分布式键值存储示例。

### 3.1 项目结构

```
mykvstore/
├── main.go           # 入口
├── server/
│   ├── server.go     # KV 服务器
│   └── state.go      # 状态机
└── client/
    └── client.go     # 客户端
```

### 3.2 状态机实现

```go
// server/state.go
package server

import (
    "bytes"
    "encoding/gob"
    "sync"
    "github.com/raft-go/raft/raft"
)

// Op 代表一个操作
type Op struct {
    Type     string // "Get", "Put", "Append"
    Key      string
    Value    string
    ClientId int64
    SeqNum   int64
}

// KVStateMachine 是键值状态机
type KVStateMachine struct {
    mu       sync.RWMutex
    store    map[string]string // 键值存储
    lastSeq  map[int64]int64   // 客户端最后处理的序号（去重）
}

func NewKVStateMachine() *KVStateMachine {
    return &KVStateMachine{
        store:   make(map[string]string),
        lastSeq: make(map[int64]int64),
    }
}

// Apply 应用一个操作
func (sm *KVStateMachine) Apply(op Op) string {
    sm.mu.Lock()
    defer sm.mu.Unlock()

    // 检查是否是重复请求
    if op.Type != "Get" && op.SeqNum <= sm.lastSeq[op.ClientId] {
        return sm.store[op.Key] // 返回之前的结果
    }

    // 执行操作
    switch op.Type {
    case "Get":
        return sm.store[op.Key]
    case "Put":
        sm.store[op.Key] = op.Value
        sm.lastSeq[op.ClientId] = op.SeqNum
    case "Append":
        sm.store[op.Key] += op.Value
        sm.lastSeq[op.ClientId] = op.SeqNum
    }

    return sm.store[op.Key]
}

// Snapshot 创建快照
func (sm *KVStateMachine) Snapshot() []byte {
    sm.mu.RLock()
    defer sm.mu.RUnlock()

    var buf bytes.Buffer
    enc := gob.NewEncoder(&buf)
    enc.Encode(sm.store)
    enc.Encode(sm.lastSeq)
    return buf.Bytes()
}

// RestoreFromSnapshot 从快照恢复
func (sm *KVStateMachine) RestoreFromSnapshot(data []byte) {
    if len(data) == 0 {
        return
    }

    sm.mu.Lock()
    defer sm.mu.Unlock()

    buf := bytes.NewBuffer(data)
    dec := gob.NewDecoder(buf)
    dec.Decode(&sm.store)
    dec.Decode(&sm.lastSeq)
}
```

### 3.3 服务器实现

```go
// server/server.go
package server

import (
    "fmt"
    "log"
    "net"
    "net/rpc"
    "sync"
    "time"

    "github.com/raft-go/raft/raft"
)

// KVServer 是键值服务器
type KVServer struct {
    mu        sync.RWMutex
    rf        *raft.Raft
    applyCh   chan raft.ApplyMsg
    stateMachine *KVStateMachine
    
    // 等待请求完成的通道
    waitCh    map[int]chan OpResult
    
    // 配置
    maxRaftStateSize int // 触发快照的阈值
}

type OpResult struct {
    Value string
    Err   string
}

// NewKVServer 创建 KV 服务器
func NewKVServer(peers []*raft.ClientEnd, me int, persister *raft.Persister) *KVServer {
    applyCh := make(chan raft.ApplyMsg, 100)
    
    kv := &KVServer{
        applyCh:      applyCh,
        stateMachine: NewKVStateMachine(),
        waitCh:       make(map[int]chan OpResult),
        maxRaftStateSize: 1024 * 1024, // 1MB
    }
    
    // 创建 Raft 节点
    kv.rf = raft.Make(peers, me, persister, applyCh)
    
    // 启动应用循环
    go kv.applyLoop()
    
    return kv
}

// applyLoop 持续处理已提交的日志
func (kv *KVServer) applyLoop() {
    for msg := range kv.applyCh {
        if msg.CommandValid {
            kv.applyCommand(msg)
        } else if msg.SnapshotValid {
            kv.applySnapshot(msg)
        }
    }
}

func (kv *KVServer) applyCommand(msg raft.ApplyMsg) {
    op := msg.Command.(Op)
    
    // 应用到状态机
    result := kv.stateMachine.Apply(op)
    
    // 通知等待的客户端
    kv.mu.Lock()
    if ch, ok := kv.waitCh[msg.CommandIndex]; ok {
        ch <- OpResult{Value: result}
        delete(kv.waitCh, msg.CommandIndex)
    }
    kv.mu.Unlock()
    
    // 检查是否需要快照
    if kv.rf.GetRaftStateSize() >= kv.maxRaftStateSize {
        snapshot := kv.stateMachine.Snapshot()
        kv.rf.Snapshot(msg.CommandIndex, snapshot)
    }
}

func (kv *KVServer) applySnapshot(msg raft.ApplyMsg) {
    kv.stateMachine.RestoreFromSnapshot(msg.Snapshot)
}

// Get 处理 Get 请求
func (kv *KVServer) Get(key string, clientId, seqNum int64) (string, error) {
    op := Op{
        Type:     "Get",
        Key:      key,
        ClientId: clientId,
        SeqNum:   seqNum,
    }
    
    result, err := kv.submitOp(op)
    if err != nil {
        return "", err
    }
    return result.Value, nil
}

// Put 处理 Put 请求
func (kv *KVServer) Put(key, value string, clientId, seqNum int64) error {
    op := Op{
        Type:     "Put",
        Key:      key,
        Value:    value,
        ClientId: clientId,
        SeqNum:   seqNum,
    }
    
    _, err := kv.submitOp(op)
    return err
}

// Append 处理 Append 请求
func (kv *KVServer) Append(key, value string, clientId, seqNum int64) error {
    op := Op{
        Type:     "Append",
        Key:      key,
        Value:    value,
        ClientId: clientId,
        SeqNum:   seqNum,
    }
    
    _, err := kv.submitOp(op)
    return err
}

// submitOp 提交操作到 Raft
func (kv *KVServer) submitOp(op Op) (OpResult, error) {
    // 提交到 Raft
    index, _, isLeader := kv.rf.Start(op)
    if !isLeader {
        return OpResult{}, fmt.Errorf("not leader")
    }
    
    // 创建等待通道
    ch := make(chan OpResult, 1)
    kv.mu.Lock()
    kv.waitCh[index] = ch
    kv.mu.Unlock()
    
    // 等待结果
    select {
    case result := <-ch:
        return result, nil
    case <-time.After(5 * time.Second):
        kv.mu.Lock()
        delete(kv.waitCh, index)
        kv.mu.Unlock()
        return OpResult{}, fmt.Errorf("timeout")
    }
}

// Kill 关闭服务器
func (kv *KVServer) Kill() {
    kv.rf.Kill()
}
```

### 3.4 启动服务器

```go
// main.go
package main

import (
    "flag"
    "fmt"
    "log"
    "net"
    "net/rpc"
    "strings"
    
    "github.com/raft-go/raft/raft"
    "mykvstore/server"
)

func main() {
    // 解析命令行参数
    id := flag.Int("id", 0, "Server ID")
    peersStr := flag.String("peers", "", "Comma-separated list of peer addresses")
    flag.Parse()
    
    // 解析 peer 地址
    addrs := strings.Split(*peersStr, ",")
    peers := make([]*raft.ClientEnd, len(addrs))
    for i, addr := range addrs {
        peers[i] = raft.NewClientEnd(strings.TrimSpace(addr))
    }
    
    // 创建持久化存储
    persister := raft.NewPersister()
    
    // 创建 KV 服务器
    kv := server.NewKVServer(peers, *id, persister)
    defer kv.Kill()
    
    // 注册 RPC 服务
    rpcServer := rpc.NewServer()
    rpcServer.RegisterName("KVServer", kv)
    
    // 监听
    addr := addrs[*id]
    listener, err := net.Listen("tcp", addr)
    if err != nil {
        log.Fatalf("Failed to listen on %s: %v", addr, err)
    }
    defer listener.Close()
    
    fmt.Printf("KV Server %d listening on %s\n", *id, addr)
    
    // 接受连接
    for {
        conn, err := listener.Accept()
        if err != nil {
            log.Printf("Accept error: %v", err)
            continue
        }
        go rpcServer.ServeConn(conn)
    }
}
```

---

## 4. 运行集群

### 4.1 启动 3 节点集群

打开 3 个终端窗口：

```bash
# 终端 1 - 节点 0
go run main.go -id 0 -peers "localhost:8000,localhost:8001,localhost:8002"

# 终端 2 - 节点 1
go run main.go -id 1 -peers "localhost:8000,localhost:8001,localhost:8002"

# 终端 3 - 节点 2
go run main.go -id 2 -peers "localhost:8000,localhost:8001,localhost:8002"
```

### 4.2 简单客户端测试

```go
// client/client.go
package main

import (
    "fmt"
    "net/rpc"
)

func main() {
    // 连接到任意节点
    client, err := rpc.Dial("tcp", "localhost:8000")
    if err != nil {
        panic(err)
    }
    
    // Put 请求
    var reply string
    err = client.Call("KVServer.Put", []string{"mykey", "myvalue"}, &reply)
    if err != nil {
        fmt.Println("Put failed:", err)
        // 如果不是 Leader，尝试其他节点
    }
    
    // Get 请求
    err = client.Call("KVServer.Get", "mykey", &reply)
    if err != nil {
        fmt.Println("Get failed:", err)
    } else {
        fmt.Println("Value:", reply)
    }
}
```

### 4.3 使用 Docker Compose

```yaml
# docker-compose.yml
version: '3'
services:
  raft-node-0:
    build: .
    command: ./mykvstore -id 0 -peers "raft-node-0:8000,raft-node-1:8001,raft-node-2:8002"
    ports:
      - "8000:8000"
    networks:
      - raft-network

  raft-node-1:
    build: .
    command: ./mykvstore -id 1 -peers "raft-node-0:8000,raft-node-1:8001,raft-node-2:8002"
    ports:
      - "8001:8001"
    networks:
      - raft-network

  raft-node-2:
    build: .
    command: ./mykvstore -id 2 -peers "raft-node-0:8000,raft-node-1:8001,raft-node-2:8002"
    ports:
      - "8002:8002"
    networks:
      - raft-network

networks:
  raft-network:
    driver: bridge
```

```bash
# 启动集群
docker-compose up -d

# 查看日志
docker-compose logs -f

# 停止集群
docker-compose down
```

---

## 5. 生产环境配置

### 5.1 推荐配置

```go
config := raft.Config{
    // 选举超时：根据网络延迟调整
    // 建议：RTT * 10 ~ RTT * 20
    ElectionTimeoutMin: 500 * time.Millisecond,  // 跨数据中心可能需要更大
    ElectionTimeoutMax: 1000 * time.Millisecond,
    
    // 心跳间隔：建议为选举超时的 1/10 ~ 1/5
    HeartbeatInterval: 100 * time.Millisecond,
    
    // 每次 RPC 最大日志数：根据网络带宽调整
    MaxLogEntriesPerRequest: 200,
    
    // 生产环境必须启用
    PreVote:     true,  // 防止网络分区导致的问题
    CheckQuorum: true,  // 防止脑裂
}

rf := raft.MakeWithConfig(peers, me, persister, applyCh, config)
```

### 5.2 持久化存储

生产环境需要真正的持久化，而不是内存存储：

```go
// 实现一个基于文件的 Persister
type FilePersister struct {
    mu       sync.Mutex
    dir      string
    stateFile    string
    snapshotFile string
}

func NewFilePersister(dir string) *FilePersister {
    return &FilePersister{
        dir:          dir,
        stateFile:    filepath.Join(dir, "raft-state"),
        snapshotFile: filepath.Join(dir, "snapshot"),
    }
}

func (p *FilePersister) Save(state []byte, snapshot []byte) {
    p.mu.Lock()
    defer p.mu.Unlock()
    
    // 原子写入（先写临时文件，再重命名）
    tmpState := p.stateFile + ".tmp"
    if err := os.WriteFile(tmpState, state, 0644); err != nil {
        log.Printf("Failed to write state: %v", err)
        return
    }
    os.Rename(tmpState, p.stateFile)
    
    tmpSnapshot := p.snapshotFile + ".tmp"
    if err := os.WriteFile(tmpSnapshot, snapshot, 0644); err != nil {
        log.Printf("Failed to write snapshot: %v", err)
        return
    }
    os.Rename(tmpSnapshot, p.snapshotFile)
}
```

### 5.3 监控指标

```go
// 获取监控指标
metrics := rf.GetMetrics()

fmt.Printf("Elections started: %d\n", metrics.ElectionsStarted)
fmt.Printf("Elections won: %d\n", metrics.ElectionsWon)
fmt.Printf("AppendEntries sent: %d\n", metrics.AppendEntriesSent)
fmt.Printf("Committed entries: %d\n", metrics.CommittedEntries)
fmt.Printf("Applied entries: %d\n", metrics.AppliedEntries)

// 集成 Prometheus
type raftCollector struct {
    rf *raft.Raft
}

func (c *raftCollector) Describe(ch chan<- *prometheus.Desc) {
    // 描述指标...
}

func (c *raftCollector) Collect(ch chan<- prometheus.Metric) {
    metrics := c.rf.GetMetrics()
    // 发送指标...
}
```

---

## 6. 常见问题排查

### 6.1 节点无法选出 Leader

**可能原因**：

1. **网络不通**
   ```bash
   # 检查端口连通性
   nc -zv localhost 8000
   nc -zv localhost 8001
   nc -zv localhost 8002
   ```

2. **选举超时太短**
   ```go
   // 增加选举超时
   config.ElectionTimeoutMin = 500 * time.Millisecond
   config.ElectionTimeoutMax = 1000 * time.Millisecond
   ```

3. **防火墙阻挡**
   ```bash
   # 检查防火墙规则
   sudo iptables -L -n
   ```

### 6.2 日志复制失败

**可能原因**：

1. **Follower 落后太多**
   ```
   解决：Leader 会自动发送快照
   ```

2. **RPC 超时**
   ```go
   // 增加 RPC 超时（修改 rpc.go）
   const RPCCallTimeout = 3 * time.Second
   ```

### 6.3 性能问题

**优化建议**：

1. **批量提交命令**
   ```go
   // 批量收集命令后一起提交
   for i := 0; i < batchSize; i++ {
       rf.Start(commands[i])
   }
   ```

2. **调整日志压缩频率**
   ```go
   // 当日志达到一定大小时创建快照
   if rf.GetRaftStateSize() > 10*1024*1024 { // 10MB
       snapshot := stateMachine.Snapshot()
       rf.Snapshot(lastApplied, snapshot)
   }
   ```

3. **调大 channel 缓冲**
   ```go
   applyCh := make(chan raft.ApplyMsg, 1000)
   ```

### 6.4 调试技巧

```go
// 启用调试日志（在 util.go 中）
const Debug = true

// 查看 Raft 状态
func printStatus(rf *raft.Raft) {
    term, isLeader := rf.GetState()
    fmt.Printf("Term: %d, IsLeader: %v, LeaderId: %d\n",
        term, isLeader, rf.GetLeaderId())
}

// 定期打印状态
go func() {
    for {
        printStatus(rf)
        time.Sleep(time.Second)
    }
}()
```

---

## 快速参考

```go
// 创建节点
rf := raft.Make(peers, me, persister, applyCh)
rf := raft.MakeWithConfig(peers, me, persister, applyCh, config)

// 提交命令（仅 Leader）
index, term, isLeader := rf.Start(command)

// 获取状态
term, isLeader := rf.GetState()
leaderId := rf.GetLeaderId()

// 创建快照
rf.Snapshot(index, snapshotData)

// 关闭节点
rf.Kill()

// 获取指标
metrics := rf.GetMetrics()
```

---

下一章：[常见问题和面试题](./05-interview-questions.md)
