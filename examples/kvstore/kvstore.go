// Package kvstore implements a simple key-value store using Raft for consensus.
// This is an example application that demonstrates how to use the Raft library.
package kvstore

import (
	"encoding/gob"
	"sync"

	"github.com/raft-go/raft/raft"
)

func init() {
	// Register types for gob encoding
	gob.Register(Op{})
}

// OpType represents the type of operation
type OpType string

const (
	OpGet    OpType = "Get"
	OpPut    OpType = "Put"
	OpAppend OpType = "Append"
)

// Op represents a key-value operation
type Op struct {
	Type     OpType
	Key      string
	Value    string
	ClientId int64
	SeqNum   int64
}

// KVStore is a replicated key-value store backed by Raft
type KVStore struct {
	mu      sync.RWMutex
	rf      *raft.Raft
	applyCh chan raft.ApplyMsg
	dead    int32

	// State
	store     map[string]string
	lastSeq   map[int64]int64         // clientId -> last processed seqNum
	waitCh    map[int]chan OpResult   // index -> channel for waiting clients
	persister *raft.Persister
}

// OpResult is the result of an operation
type OpResult struct {
	Value string
	Err   string
}

// NewKVStore creates a new KVStore instance
func NewKVStore(rf *raft.Raft, applyCh chan raft.ApplyMsg) *KVStore {
	kv := &KVStore{
		rf:      rf,
		applyCh: applyCh,
		store:   make(map[string]string),
		lastSeq: make(map[int64]int64),
		waitCh:  make(map[int]chan OpResult),
	}

	go kv.applier()
	return kv
}

// Get retrieves a value from the store
func (kv *KVStore) Get(key string, clientId int64, seqNum int64) (string, error) {
	op := Op{
		Type:     OpGet,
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

// Put sets a value in the store
func (kv *KVStore) Put(key, value string, clientId int64, seqNum int64) error {
	op := Op{
		Type:     OpPut,
		Key:      key,
		Value:    value,
		ClientId: clientId,
		SeqNum:   seqNum,
	}

	_, err := kv.submitOp(op)
	return err
}

// Append appends to a value in the store
func (kv *KVStore) Append(key, value string, clientId int64, seqNum int64) error {
	op := Op{
		Type:     OpAppend,
		Key:      key,
		Value:    value,
		ClientId: clientId,
		SeqNum:   seqNum,
	}

	_, err := kv.submitOp(op)
	return err
}

// submitOp submits an operation to Raft and waits for completion
func (kv *KVStore) submitOp(op Op) (OpResult, error) {
	index, _, isLeader := kv.rf.Start(op)
	if !isLeader {
		return OpResult{Err: "not leader"}, nil
	}

	kv.mu.Lock()
	ch := make(chan OpResult, 1)
	kv.waitCh[index] = ch
	kv.mu.Unlock()

	defer func() {
		kv.mu.Lock()
		delete(kv.waitCh, index)
		kv.mu.Unlock()
	}()

	// Wait for result
	select {
	case result := <-ch:
		return result, nil
	}
}

// applier processes committed entries from Raft
func (kv *KVStore) applier() {
	for msg := range kv.applyCh {
		if msg.CommandValid {
			kv.applyCommand(msg)
		} else if msg.SnapshotValid {
			kv.applySnapshot(msg)
		}
	}
}

// applyCommand applies a committed command to the state machine
func (kv *KVStore) applyCommand(msg raft.ApplyMsg) {
	op := msg.Command.(Op)

	kv.mu.Lock()
	defer kv.mu.Unlock()

	// Check for duplicate
	if op.SeqNum <= kv.lastSeq[op.ClientId] && op.Type != OpGet {
		// Duplicate, already processed
		if ch, ok := kv.waitCh[msg.CommandIndex]; ok {
			ch <- OpResult{Value: kv.store[op.Key]}
		}
		return
	}

	// Apply operation
	var result OpResult
	switch op.Type {
	case OpGet:
		result.Value = kv.store[op.Key]
	case OpPut:
		kv.store[op.Key] = op.Value
		kv.lastSeq[op.ClientId] = op.SeqNum
	case OpAppend:
		kv.store[op.Key] += op.Value
		kv.lastSeq[op.ClientId] = op.SeqNum
	}

	// Notify waiting client
	if ch, ok := kv.waitCh[msg.CommandIndex]; ok {
		ch <- result
	}
}

// applySnapshot applies a snapshot to the state machine
func (kv *KVStore) applySnapshot(msg raft.ApplyMsg) {
	// In a real implementation, deserialize the snapshot
	// and restore the state
}

// Kill stops the KV store
func (kv *KVStore) Kill() {
	kv.rf.Kill()
}
