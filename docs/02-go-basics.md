# Go 语言基础知识

> 🎯 本文档介绍阅读本 Raft 库代码所需的 Go 语言知识，适合 Go 语言初学者。

## 目录

1. [Go 语言简介](#1-go-语言简介)
2. [基础语法快速入门](#2-基础语法快速入门)
3. [并发编程基础](#3-并发编程基础)
4. [接口和结构体](#4-接口和结构体)
5. [错误处理](#5-错误处理)
6. [本库使用的关键特性](#6-本库使用的关键特性)

---

## 1. Go 语言简介

### 1.1 为什么 Raft 实现选择 Go？

Go 语言特别适合实现分布式系统：

| 特性 | 对 Raft 的帮助 |
|-----|--------------|
| **原生并发支持** | goroutine 轻松处理并发 RPC |
| **内置 RPC 库** | 简化节点间通信 |
| **简洁语法** | 代码易读、易维护 |
| **静态类型** | 编译时捕获错误 |
| **垃圾回收** | 无需手动内存管理 |
| **高性能** | 接近 C 语言的性能 |

### 1.2 Go 环境准备

```bash
# 安装 Go（macOS）
brew install go

# 安装 Go（Linux）
wget https://go.dev/dl/go1.21.0.linux-amd64.tar.gz
sudo tar -C /usr/local -xzf go1.21.0.linux-amd64.tar.gz

# 验证安装
go version
```

---

## 2. 基础语法快速入门

### 2.1 包和导入

```go
// 每个 Go 文件都属于一个包
package raft

// 导入其他包
import (
    "fmt"           // 格式化输出
    "sync"          // 同步原语
    "time"          // 时间相关
    "encoding/gob"  // 序列化
)
```

### 2.2 变量声明

```go
// 方式 1：var 关键字
var currentTerm int           // 默认值为 0
var votedFor int = -1         // 显式初始化
var log []LogEntry           // 切片（动态数组）

// 方式 2：短声明（只能在函数内使用）
state := Follower            // 自动推断类型
peers := make([]*ClientEnd, 0) // 创建切片

// 常量
const (
    Follower  NodeState = iota  // 0
    Candidate                    // 1
    Leader                       // 2
)
```

### 2.3 函数定义

```go
// 基本函数
func randomElectionTimeout() time.Duration {
    return time.Duration(150 + rand.Intn(150)) * time.Millisecond
}

// 多返回值（Go 的特色）
func (rf *Raft) GetState() (int, bool) {
    rf.mu.RLock()
    defer rf.mu.RUnlock()
    return rf.currentTerm, rf.state == Leader
}

// 返回值命名
func (rf *Raft) getLastLogIndexAndTerm() (index int, term int) {
    if len(rf.log) == 0 {
        return rf.snapshotIndex, rf.snapshotTerm
    }
    lastEntry := rf.log[len(rf.log)-1]
    return rf.snapshotIndex + len(rf.log), lastEntry.Term
}
```

### 2.4 控制流

```go
// if 语句（可以带初始化语句）
if term, isLeader := rf.GetState(); isLeader {
    // 是 Leader
}

// for 循环（Go 只有 for，没有 while）
for i := 0; i < len(rf.peers); i++ {
    // 遍历所有节点
}

// for 模拟 while
for rf.state == Leader {
    // 持续作为 Leader
}

// for range 遍历
for i, peer := range rf.peers {
    if i == rf.me {
        continue  // 跳过自己
    }
    // 处理其他节点
}

// switch 语句
switch rf.state {
case Follower:
    // 处理 Follower 逻辑
case Candidate:
    // 处理 Candidate 逻辑
case Leader:
    // 处理 Leader 逻辑
}
```

### 2.5 切片（Slice）

切片是 Go 中最常用的数据结构，本库大量使用：

```go
// 创建切片
log := make([]LogEntry, 0)        // 空切片
log := make([]LogEntry, 10)       // 10 个元素，都是零值
log := make([]LogEntry, 0, 100)   // 长度 0，容量 100

// 追加元素
rf.log = append(rf.log, entry)

// 切片操作
entries := rf.log[startIndex:]      // 从 startIndex 到末尾
entries := rf.log[:endIndex]        // 从开头到 endIndex
entries := rf.log[start:end]        // 从 start 到 end

// 复制切片（避免共享底层数组）
newLog := make([]LogEntry, len(rf.log))
copy(newLog, rf.log)
```

### 2.6 Map（映射）

```go
// 创建 map
store := make(map[string]string)
lastContact := make(map[int]time.Time)

// 添加/更新
store["key"] = "value"
lastContact[serverId] = time.Now()

// 读取（带存在性检查）
if value, ok := store["key"]; ok {
    // key 存在，value 是对应的值
} else {
    // key 不存在
}

// 删除
delete(store, "key")

// 遍历
for key, value := range store {
    fmt.Printf("%s: %s\n", key, value)
}
```

---

## 3. 并发编程基础

### 3.1 Goroutine（协程）

Goroutine 是 Go 的轻量级线程，本库大量使用：

```go
// 启动一个 goroutine
go func() {
    // 异步执行的代码
}()

// 带参数的 goroutine（注意闭包陷阱！）
for i := range rf.peers {
    if i == rf.me {
        continue
    }
    // ❌ 错误：i 会被共享
    go func() {
        rf.sendRequestVote(i, args, reply)
    }()
    
    // ✅ 正确：传递参数的副本
    go func(server int) {
        rf.sendRequestVote(server, args, reply)
    }(i)
}
```

### 3.2 互斥锁（Mutex）

保护共享数据的并发访问：

```go
import "sync"

type Raft struct {
    mu sync.RWMutex  // 读写锁
    // ... 其他字段
}

// 写操作使用写锁
func (rf *Raft) becomeLeader() {
    rf.mu.Lock()
    defer rf.mu.Unlock()  // 函数返回时自动解锁
    
    rf.state = Leader
    // 其他操作...
}

// 读操作使用读锁（允许多个读者）
func (rf *Raft) GetState() (int, bool) {
    rf.mu.RLock()
    defer rf.mu.RUnlock()
    return rf.currentTerm, rf.state == Leader
}
```

**锁的注意事项**：

```go
// ❌ 错误：重复加锁导致死锁
func (rf *Raft) foo() {
    rf.mu.Lock()
    rf.bar()  // 如果 bar 也加锁，就死锁了
    rf.mu.Unlock()
}

// ✅ 正确：内部方法假设锁已持有
func (rf *Raft) foo() {
    rf.mu.Lock()
    rf.barLocked()  // 命名表明调用者需要持有锁
    rf.mu.Unlock()
}
```

### 3.3 条件变量（Cond）

等待特定条件满足：

```go
type Raft struct {
    mu        sync.RWMutex
    applyCond *sync.Cond  // 条件变量
}

// 初始化
rf.applyCond = sync.NewCond(&rf.mu)

// 等待条件（在 applier 中使用）
func (rf *Raft) applier() {
    for !rf.killed() {
        rf.mu.Lock()
        
        // 等待有新日志可以应用
        for rf.lastApplied >= rf.commitIndex && !rf.killed() {
            rf.applyCond.Wait()  // 释放锁并等待
        }
        
        // 被唤醒后，锁已经重新获取
        // 处理日志...
        
        rf.mu.Unlock()
    }
}

// 通知等待者
func (rf *Raft) advanceCommitIndex() {
    rf.commitIndex = newCommitIndex
    rf.applyCond.Signal()  // 唤醒一个等待者
    // 或 rf.applyCond.Broadcast() 唤醒所有等待者
}
```

### 3.4 Channel（通道）

Goroutine 之间的通信：

```go
// 创建 channel
applyCh := make(chan ApplyMsg, 100)  // 带缓冲的 channel

// 发送数据
applyCh <- ApplyMsg{
    CommandValid: true,
    Command:      entry.Command,
    CommandIndex: entry.Index,
}

// 接收数据
msg := <-applyCh

// 非阻塞发送/接收
select {
case applyCh <- msg:
    // 发送成功
default:
    // channel 已满，处理备选方案
}

// 带超时的接收
select {
case msg := <-applyCh:
    // 收到消息
case <-time.After(time.Second):
    // 超时
}

// 遍历 channel（直到关闭）
for msg := range applyCh {
    // 处理每个消息
}
```

### 3.5 原子操作

对于简单的计数器，原子操作比锁更高效：

```go
import "sync/atomic"

type Raft struct {
    dead int32  // 使用 int32 配合原子操作
}

// 设置值
func (rf *Raft) Kill() {
    atomic.StoreInt32(&rf.dead, 1)
}

// 读取值
func (rf *Raft) killed() bool {
    return atomic.LoadInt32(&rf.dead) == 1
}
```

---

## 4. 接口和结构体

### 4.1 结构体定义

```go
// 定义结构体
type LogEntry struct {
    Term    int         // 任期
    Index   int         // 索引
    Command interface{} // 命令（可以是任意类型）
}

type Raft struct {
    mu        sync.RWMutex    // 锁
    peers     []*ClientEnd    // 指针切片
    persister *Persister      // 指针
    me        int             // 值类型
    
    currentTerm int
    votedFor    int
    log         []LogEntry    // 切片
    
    // ... 更多字段
}

// 创建结构体实例
entry := LogEntry{
    Term:    1,
    Index:   1,
    Command: "x=1",
}

// 指针 vs 值
rf := &Raft{...}  // 指针，可以修改
entry := LogEntry{...}  // 值，传递时会复制
```

### 4.2 方法定义

```go
// 值接收者（不能修改接收者）
func (s NodeState) String() string {
    switch s {
    case Follower:
        return "Follower"
    // ...
    }
}

// 指针接收者（可以修改接收者）
func (rf *Raft) becomeFollower(term int) {
    rf.state = Follower  // 修改字段
    rf.currentTerm = term
    rf.votedFor = -1
}
```

### 4.3 接口

```go
// 定义接口
type Persister interface {
    Save(state []byte, snapshot []byte)
    ReadRaftState() []byte
    ReadSnapshot() []byte
}

// 任何实现了这些方法的类型都满足接口
// Go 没有显式的 "implements" 关键字
```

### 4.4 空接口和类型断言

```go
// interface{} 可以存储任意类型
type LogEntry struct {
    Command interface{}  // 可以是任意命令
}

// 类型断言
func (kv *KVStore) applyCommand(msg raft.ApplyMsg) {
    op := msg.Command.(Op)  // 断言为 Op 类型
    
    // 带检查的类型断言
    if op, ok := msg.Command.(Op); ok {
        // 类型正确
    }
}
```

---

## 5. 错误处理

### 5.1 错误返回

```go
import "errors"

// 定义错误
var ErrRPCTimeout = errors.New("rpc call timeout")

// 返回错误
func (rf *Raft) encodeState() ([]byte, error) {
    // ...
    if err := encoder.Encode(state); err != nil {
        return nil, fmt.Errorf("failed to encode: %w", err)
    }
    return data, nil
}

// 处理错误
data, err := rf.encodeState()
if err != nil {
    log.Printf("Error: %v", err)
    return
}
```

### 5.2 defer 语句

在函数返回前执行清理操作：

```go
func (rf *Raft) GetState() (int, bool) {
    rf.mu.RLock()
    defer rf.mu.RUnlock()  // 无论如何返回，都会解锁
    
    return rf.currentTerm, rf.state == Leader
}

// 多个 defer 按 LIFO 顺序执行
func example() {
    defer fmt.Println("1")
    defer fmt.Println("2")
    defer fmt.Println("3")
}
// 输出: 3, 2, 1
```

### 5.3 panic 和 recover

```go
// panic 终止程序（用于不可恢复的错误）
func MakeWithConfig(peers []*ClientEnd, me int, ...) *Raft {
    if len(peers) == 0 {
        panic("raft: peers cannot be nil or empty")
    }
    // ...
}

// recover 捕获 panic（很少使用）
func safeCall() {
    defer func() {
        if r := recover(); r != nil {
            log.Printf("Recovered from panic: %v", r)
        }
    }()
    
    // 可能 panic 的代码
}
```

---

## 6. 本库使用的关键特性

### 6.1 Timer（定时器）

```go
import "time"

// 创建一次性定时器
timer := time.AfterFunc(duration, func() {
    // 超时后执行
})

// 重置定时器
timer.Reset(newDuration)

// 停止定时器
timer.Stop()

// 示例：选举定时器
func (rf *Raft) startElectionTimer() {
    timeout := rf.randomElectionTimeout()
    rf.electionTimer = time.AfterFunc(timeout, rf.electionTimeoutHandler)
}
```

### 6.2 RPC（远程过程调用）

```go
import "net/rpc"

// 服务端注册
server := rpc.NewServer()
server.RegisterName("RaftRPCServer", &RaftRPCServer{rf: rf})

// 客户端调用
client, _ := rpc.Dial("tcp", "localhost:8000")
var reply RequestVoteReply
err := client.Call("RaftRPCServer.RequestVote", &args, &reply)

// 异步调用（带超时）
call := client.Go("RaftRPCServer.RequestVote", &args, &reply, nil)
select {
case <-call.Done:
    // 调用完成
case <-time.After(time.Second):
    // 超时
}
```

### 6.3 gob 编码（序列化）

```go
import (
    "bytes"
    "encoding/gob"
)

// 序列化
func encode(state PersistentState) []byte {
    var buf bytes.Buffer
    enc := gob.NewEncoder(&buf)
    enc.Encode(state)
    return buf.Bytes()
}

// 反序列化
func decode(data []byte) PersistentState {
    var state PersistentState
    buf := bytes.NewBuffer(data)
    dec := gob.NewDecoder(buf)
    dec.Decode(&state)
    return state
}

// 注册自定义类型（在 init 中）
func init() {
    gob.Register(Op{})  // 让 gob 知道这个类型
}
```

### 6.4 常用代码模式

**模式 1：锁定-检查-操作**

```go
func (rf *Raft) someOperation() {
    rf.mu.Lock()
    defer rf.mu.Unlock()
    
    // 检查状态
    if rf.state != Leader {
        return
    }
    
    // 执行操作
    // ...
}
```

**模式 2：并行发送 RPC**

```go
func (rf *Raft) broadcastRequestVote() {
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
            
            // 处理回复
        }(i)
    }
}
```

**模式 3：条件等待**

```go
func (rf *Raft) applier() {
    for !rf.killed() {
        rf.mu.Lock()
        
        // 等待条件
        for !condition && !rf.killed() {
            rf.applyCond.Wait()
        }
        
        if rf.killed() {
            rf.mu.Unlock()
            return
        }
        
        // 收集数据
        data := collectData()
        rf.mu.Unlock()
        
        // 释放锁后处理数据
        processData(data)
    }
}
```

---

## 快速参考卡片

```go
// ===== 声明 =====
var x int                    // 声明
x := 10                      // 短声明
const Y = 100                // 常量

// ===== 集合 =====
slice := make([]T, len)      // 切片
slice = append(slice, elem)  // 追加
m := make(map[K]V)           // map
m[key] = value               // 添加
value, ok := m[key]          // 查找

// ===== 并发 =====
go func() { }()              // goroutine
mu.Lock() / mu.Unlock()      // 互斥锁
mu.RLock() / mu.RUnlock()    // 读锁
cond.Wait() / cond.Signal()  // 条件变量
ch <- v / v = <-ch           // channel

// ===== 错误处理 =====
if err != nil { return err } // 错误检查
defer cleanup()              // 延迟执行

// ===== 类型 =====
type S struct { }            // 结构体
func (s *S) Method() { }     // 方法
x.(Type)                     // 类型断言
```

---

下一章：[代码详解](./03-code-walkthrough.md)
