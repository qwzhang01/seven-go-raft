package raft

import (
	"fmt"
	"sync"
	"sync/atomic"
	"time"
)

// Make creates a new Raft server instance.
//
// peers is an array of ClientEnds for RPC communication with other servers.
// me is the index of this server in the peers array.
// persister is where Raft stores its persistent state.
// applyCh is a channel where Raft sends committed log entries to the service.
//
// Make() returns immediately; the service should initiate communication
// with other servers by calling the appropriate methods.
func Make(peers []*ClientEnd, me int, persister *Persister, applyCh chan ApplyMsg) *Raft {
	return MakeWithConfig(peers, me, persister, applyCh, DefaultConfig())
}

// MakeWithConfig creates a new Raft server with custom configuration.
func MakeWithConfig(peers []*ClientEnd, me int, persister *Persister, applyCh chan ApplyMsg, config Config) *Raft {
	// Validate inputs
	if len(peers) == 0 {
		panic("raft: peers cannot be nil or empty")
	}
	if me < 0 || me >= len(peers) {
		panic(fmt.Sprintf("raft: invalid me index %d for %d peers", me, len(peers)))
	}
	if persister == nil {
		panic("raft: persister cannot be nil")
	}
	if applyCh == nil {
		panic("raft: applyCh cannot be nil")
	}

	// Validate and fix config
	config = config.WithSafeDefaults()

	rf := &Raft{
		peers:          peers,
		persister:      persister,
		me:             me,
		applyCh:        applyCh,
		config:         config,
		dead:           0,
		currentTerm:    0,
		votedFor:       -1,
		log:            make([]LogEntry, 0),
		commitIndex:    0,
		lastApplied:    0,
		state:          Follower,
		leaderId:       -1,
		nextIndex:      nil,
		matchIndex:     nil,
		snapshotIndex:  0,
		snapshotTerm:   0,
		preVoteGranted: make(map[int]bool),
		lastContact:    make(map[int]time.Time),
		metrics:        &RaftMetrics{},
	}

	rf.applyCond = sync.NewCond(&rf.mu)

	// Initialize from persisted state (if any)
	rf.readPersist(persister.ReadRaftState())

	// Restore snapshot if exists
	snapshot := persister.ReadSnapshot()
	if len(snapshot) > 0 && rf.snapshotIndex > 0 {
		// Ensure commitIndex and lastApplied are at least snapshotIndex
		if rf.commitIndex < rf.snapshotIndex {
			rf.commitIndex = rf.snapshotIndex
		}
		if rf.lastApplied < rf.snapshotIndex {
			rf.lastApplied = rf.snapshotIndex
		}
	}

	// Start the applier goroutine
	go rf.applier()

	// Start election timer
	rf.mu.Lock()
	rf.startElectionTimer()
	rf.mu.Unlock()

	DPrintf("[%d] Raft server started (term=%d, votedFor=%d, logLen=%d, snapshotIndex=%d)",
		rf.me, rf.currentTerm, rf.votedFor, len(rf.log), rf.snapshotIndex)

	return rf
}

// Kill shuts down this Raft server.
// The tester doesn't halt goroutines created by Raft after each test,
// but it does call Kill(). Your code can use killed() to check whether
// Kill() has been called. The use of atomic avoids the need for a lock.
func (rf *Raft) Kill() {
	atomic.StoreInt32(&rf.dead, 1)

	rf.mu.Lock()
	rf.stopElectionTimer()
	if rf.heartbeatTimer != nil {
		rf.heartbeatTimer.Stop()
		rf.heartbeatTimer = nil
	}
	if rf.quorumCheckTimer != nil {
		rf.quorumCheckTimer.Stop()
		rf.quorumCheckTimer = nil
	}
	rf.applyCond.Broadcast() // Wake up applier to exit
	rf.mu.Unlock()

	// Close all peer connections
	for _, peer := range rf.peers {
		if peer != nil {
			peer.Close()
		}
	}

	DPrintf("[%d] Raft server killed", rf.me)
}

// killed checks whether Kill() has been called on this Raft server.
func (rf *Raft) killed() bool {
	z := atomic.LoadInt32(&rf.dead)
	return z == 1
}

// Me returns this server's index in the peers array
func (rf *Raft) Me() int {
	return rf.me
}

// NumPeers returns the number of peers in the cluster
func (rf *Raft) NumPeers() int {
	return len(rf.peers)
}
