package raft

import (
	"bytes"
	"encoding/gob"
	"fmt"
	"hash/crc32"
	"sync"
)

// Persister provides an interface for Raft to save its persistent state.
// A real implementation would store this to disk.
type Persister struct {
	mu        sync.Mutex
	raftstate []byte
	snapshot  []byte
}

// NewPersister creates a new Persister
func NewPersister() *Persister {
	return &Persister{}
}

// Clone creates a copy of the persister for testing
func (ps *Persister) Clone() *Persister {
	ps.mu.Lock()
	defer ps.mu.Unlock()
	np := NewPersister()
	np.raftstate = make([]byte, len(ps.raftstate))
	copy(np.raftstate, ps.raftstate)
	np.snapshot = make([]byte, len(ps.snapshot))
	copy(np.snapshot, ps.snapshot)
	return np
}

// ReadRaftState returns the stored Raft state
func (ps *Persister) ReadRaftState() []byte {
	ps.mu.Lock()
	defer ps.mu.Unlock()
	if ps.raftstate == nil {
		return nil
	}
	return append([]byte{}, ps.raftstate...)
}

// RaftStateSize returns the size of the stored Raft state
func (ps *Persister) RaftStateSize() int {
	ps.mu.Lock()
	defer ps.mu.Unlock()
	return len(ps.raftstate)
}

// Save saves both Raft state and snapshot atomically
func (ps *Persister) Save(raftstate []byte, snapshot []byte) {
	ps.mu.Lock()
	defer ps.mu.Unlock()
	// Make copies to prevent external modifications
	ps.raftstate = make([]byte, len(raftstate))
	copy(ps.raftstate, raftstate)
	ps.snapshot = make([]byte, len(snapshot))
	copy(ps.snapshot, snapshot)
}

// SaveRaftState saves only the Raft state
func (ps *Persister) SaveRaftState(state []byte) {
	ps.mu.Lock()
	defer ps.mu.Unlock()
	// Make a copy to prevent external modifications
	ps.raftstate = make([]byte, len(state))
	copy(ps.raftstate, state)
}

// ReadSnapshot returns the stored snapshot
func (ps *Persister) ReadSnapshot() []byte {
	ps.mu.Lock()
	defer ps.mu.Unlock()
	if ps.snapshot == nil {
		return nil
	}
	return append([]byte{}, ps.snapshot...)
}

// SnapshotSize returns the size of the stored snapshot
func (ps *Persister) SnapshotSize() int {
	ps.mu.Lock()
	defer ps.mu.Unlock()
	return len(ps.snapshot)
}

// PersistentState holds the state that must be persisted
type PersistentState struct {
	CurrentTerm   int
	VotedFor      int
	Log           []LogEntry
	SnapshotIndex int
	SnapshotTerm  int
	Checksum      uint32 // CRC32 checksum for data integrity
}

// persist saves Raft's persistent state to stable storage
// Must be called with rf.mu held
func (rf *Raft) persist() {
	data, err := rf.encodeState()
	if err != nil {
		DPrintf("[%d] CRITICAL: Failed to encode state: %v", rf.me, err)
		return
	}
	rf.persister.SaveRaftState(data)
}

// persistWithSnapshot saves both Raft state and snapshot atomically
// Must be called with rf.mu held
func (rf *Raft) persistWithSnapshot(snapshot []byte) {
	data, err := rf.encodeState()
	if err != nil {
		DPrintf("[%d] CRITICAL: Failed to encode state for snapshot: %v", rf.me, err)
		return
	}
	rf.persister.Save(data, snapshot)
}

// encodeState encodes the persistent state to bytes with checksum
// Must be called with rf.mu held
func (rf *Raft) encodeState() ([]byte, error) {
	w := new(bytes.Buffer)
	e := gob.NewEncoder(w)

	// First encode without checksum to calculate it
	state := PersistentState{
		CurrentTerm:   rf.currentTerm,
		VotedFor:      rf.votedFor,
		Log:           rf.log,
		SnapshotIndex: rf.snapshotIndex,
		SnapshotTerm:  rf.snapshotTerm,
		Checksum:      0,
	}

	// Calculate checksum on the raw data
	checksumData := new(bytes.Buffer)
	checksumEncoder := gob.NewEncoder(checksumData)
	if err := checksumEncoder.Encode(state); err != nil {
		return nil, fmt.Errorf("failed to encode state for checksum: %w", err)
	}
	state.Checksum = crc32.ChecksumIEEE(checksumData.Bytes())

	// Encode with checksum
	if err := e.Encode(state); err != nil {
		return nil, fmt.Errorf("failed to encode state: %w", err)
	}

	return w.Bytes(), nil
}

// readPersist restores previously persisted state
func (rf *Raft) readPersist(data []byte) {
	if len(data) < 1 {
		return
	}

	r := bytes.NewBuffer(data)
	d := gob.NewDecoder(r)

	var state PersistentState
	if err := d.Decode(&state); err != nil {
		DPrintf("[%d] CRITICAL: Failed to decode state: %v", rf.me, err)
		return
	}

	// Verify checksum
	savedChecksum := state.Checksum
	state.Checksum = 0
	checksumData := new(bytes.Buffer)
	checksumEncoder := gob.NewEncoder(checksumData)
	if err := checksumEncoder.Encode(state); err != nil {
		DPrintf("[%d] WARNING: Failed to compute checksum for verification: %v", rf.me, err)
	} else {
		computedChecksum := crc32.ChecksumIEEE(checksumData.Bytes())
		if savedChecksum != 0 && savedChecksum != computedChecksum {
			DPrintf("[%d] WARNING: Checksum mismatch! Saved=%d, Computed=%d. Data may be corrupted.",
				rf.me, savedChecksum, computedChecksum)
			// Continue anyway - in production, you might want to panic or recover
		}
	}

	// Validate state before applying
	if state.CurrentTerm < 0 {
		DPrintf("[%d] WARNING: Invalid currentTerm %d in persisted state", rf.me, state.CurrentTerm)
		state.CurrentTerm = 0
	}
	if state.SnapshotIndex < 0 {
		DPrintf("[%d] WARNING: Invalid snapshotIndex %d in persisted state", rf.me, state.SnapshotIndex)
		state.SnapshotIndex = 0
	}

	rf.currentTerm = state.CurrentTerm
	rf.votedFor = state.VotedFor
	rf.log = state.Log
	rf.snapshotIndex = state.SnapshotIndex
	rf.snapshotTerm = state.SnapshotTerm

	// Initialize commit and apply indices based on snapshot
	rf.commitIndex = rf.snapshotIndex
	rf.lastApplied = rf.snapshotIndex

	DPrintf("[%d] Restored state: term=%d, votedFor=%d, logLen=%d, snapshotIndex=%d",
		rf.me, rf.currentTerm, rf.votedFor, len(rf.log), rf.snapshotIndex)
}
