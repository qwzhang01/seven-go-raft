// Package raft implements the Raft consensus algorithm.
//
// Raft is a consensus algorithm designed to be easy to understand.
// It's equivalent to Paxos in fault-tolerance and performance.
// The difference is that it's decomposed into relatively independent subproblems,
// and it cleanly addresses all major pieces needed for practical systems.
//
// Reference: https://raft.github.io/raft.pdf
package raft

import (
	"fmt"
	"sync"
	"time"
)

// NodeState represents the current state of a Raft node
type NodeState int

const (
	// Follower is the default state of a node
	Follower NodeState = iota
	// Candidate is the state when a node is trying to become leader
	Candidate
	// Leader is the state when a node has been elected as leader
	Leader
)

func (s NodeState) String() string {
	switch s {
	case Follower:
		return "Follower"
	case Candidate:
		return "Candidate"
	case Leader:
		return "Leader"
	default:
		return "Unknown"
	}
}

// LogEntry represents a single entry in the Raft log
type LogEntry struct {
	Term    int         // term when entry was received by leader
	Index   int         // position of entry in the log (1-indexed)
	Command interface{} // command for state machine
}

// ApplyMsg represents a message sent from Raft to the service
// Each time a new entry is committed to the log, Raft sends
// an ApplyMsg to the service (or tester)
type ApplyMsg struct {
	CommandValid bool        // true if this is a command (not snapshot)
	Command      interface{} // the command to apply
	CommandIndex int         // the index of the command
	CommandTerm  int         // the term of the command

	// For snapshot
	SnapshotValid bool   // true if this is a snapshot
	Snapshot      []byte // raw snapshot data
	SnapshotTerm  int    // term of the last included entry
	SnapshotIndex int    // index of the last included entry
}

// Config holds the configuration for a Raft node
type Config struct {
	// ElectionTimeoutMin is the minimum election timeout in milliseconds
	ElectionTimeoutMin time.Duration
	// ElectionTimeoutMax is the maximum election timeout in milliseconds
	ElectionTimeoutMax time.Duration
	// HeartbeatInterval is the interval between heartbeats in milliseconds
	HeartbeatInterval time.Duration
	// MaxLogEntriesPerRequest is the maximum number of log entries per AppendEntries RPC
	MaxLogEntriesPerRequest int
	// PreVote enables the Pre-Vote extension to prevent disruption from partitioned nodes
	// When enabled, a candidate first checks if it can win an election before incrementing its term
	PreVote bool
	// CheckQuorum enables the check quorum mechanism for Leader
	// Leader steps down if it doesn't receive heartbeat responses from a majority within election timeout
	CheckQuorum bool
}

// DefaultConfig returns a Config with reasonable default values
func DefaultConfig() Config {
	return Config{
		ElectionTimeoutMin:      150 * time.Millisecond,
		ElectionTimeoutMax:      300 * time.Millisecond,
		HeartbeatInterval:       50 * time.Millisecond,
		MaxLogEntriesPerRequest: 100,
		PreVote:                 true, // Enable by default for production safety
		CheckQuorum:             true, // Enable by default for production safety
	}
}

// Validate checks if the configuration is valid and returns an error if not
func (c *Config) Validate() error {
	if c.ElectionTimeoutMin <= 0 {
		return fmt.Errorf("ElectionTimeoutMin must be positive, got %v", c.ElectionTimeoutMin)
	}
	if c.ElectionTimeoutMax <= c.ElectionTimeoutMin {
		return fmt.Errorf("ElectionTimeoutMax (%v) must be greater than ElectionTimeoutMin (%v)",
			c.ElectionTimeoutMax, c.ElectionTimeoutMin)
	}
	if c.HeartbeatInterval <= 0 {
		return fmt.Errorf("HeartbeatInterval must be positive, got %v", c.HeartbeatInterval)
	}
	if c.HeartbeatInterval >= c.ElectionTimeoutMin {
		return fmt.Errorf("HeartbeatInterval (%v) should be less than ElectionTimeoutMin (%v) to prevent unnecessary elections",
			c.HeartbeatInterval, c.ElectionTimeoutMin)
	}
	if c.MaxLogEntriesPerRequest <= 0 {
		return fmt.Errorf("MaxLogEntriesPerRequest must be positive, got %d", c.MaxLogEntriesPerRequest)
	}
	return nil
}

// WithSafeDefaults returns a copy of the config with any invalid values replaced by safe defaults
func (c Config) WithSafeDefaults() Config {
	defaults := DefaultConfig()
	if c.ElectionTimeoutMin <= 0 {
		c.ElectionTimeoutMin = defaults.ElectionTimeoutMin
	}
	if c.ElectionTimeoutMax <= c.ElectionTimeoutMin {
		c.ElectionTimeoutMax = c.ElectionTimeoutMin + 150*time.Millisecond
	}
	if c.HeartbeatInterval <= 0 || c.HeartbeatInterval >= c.ElectionTimeoutMin {
		c.HeartbeatInterval = c.ElectionTimeoutMin / 3
	}
	if c.MaxLogEntriesPerRequest <= 0 {
		c.MaxLogEntriesPerRequest = defaults.MaxLogEntriesPerRequest
	}
	return c
}

// Raft represents a single Raft peer
type Raft struct {
	mu        sync.RWMutex    // Lock to protect shared access to this peer's state
	peers     []*ClientEnd    // RPC end points of all peers
	persister *Persister      // Object to hold this peer's persisted state
	me        int             // this peer's index into peers[]
	dead      int32           // set by Kill()
	applyCh   chan ApplyMsg   // channel to send committed entries to service
	applyCond *sync.Cond      // condition variable to wake up applier

	// Persistent state on all servers (Updated on stable storage before responding to RPCs)
	currentTerm int        // latest term server has seen (initialized to 0 on first boot)
	votedFor    int        // candidateId that received vote in current term (or -1 if none)
	log         []LogEntry // log entries; first index is 1

	// Volatile state on all servers
	commitIndex int // index of highest log entry known to be committed (initialized to 0)
	lastApplied int // index of highest log entry applied to state machine (initialized to 0)

	// Volatile state on leaders (Reinitialized after election)
	nextIndex  []int // for each server, index of the next log entry to send
	matchIndex []int // for each server, index of highest log entry known to be replicated

	// Additional state
	state              NodeState     // current state (Follower, Candidate, or Leader)
	leaderId           int           // current leader id (-1 if none)
	electionTimer      *time.Timer   // timer for election timeout
	heartbeatTimer     *time.Timer   // timer for heartbeat (leader only)
	config             Config        // configuration
	lastHeartbeat      time.Time     // time of last heartbeat received
	snapshotIndex      int           // the index of the last entry in the snapshot
	snapshotTerm       int           // the term of the last entry in the snapshot

	// Pre-Vote state (for disruption prevention)
	preVoteGranted map[int]bool // tracks pre-vote grants received

	// Leader lease / Check quorum state
	lastContact      map[int]time.Time // last successful contact time with each peer
	quorumCheckTimer *time.Timer       // timer to check quorum periodically

	// Metrics for monitoring
	metrics *RaftMetrics
}

// RaftMetrics holds monitoring metrics for the Raft node
type RaftMetrics struct {
	mu                sync.RWMutex
	ElectionsStarted  int64         // number of elections started
	ElectionsWon      int64         // number of elections won
	AppendEntriesSent int64         // number of AppendEntries RPCs sent
	SnapshotsSent     int64         // number of snapshots sent
	SnapshotsReceived int64         // number of snapshots received
	LastElectionTime  time.Time     // time of last election
	LeaderChanges     int64         // number of leader changes observed
	TermChanges       int64         // number of term changes
	CommittedEntries  int64         // total entries committed
	AppliedEntries    int64         // total entries applied
}

// GetMetrics returns a copy of the current metrics
func (rf *Raft) GetMetrics() *RaftMetrics {
	if rf.metrics == nil {
		return &RaftMetrics{}
	}
	rf.metrics.mu.RLock()
	defer rf.metrics.mu.RUnlock()
	// Return a copy without the mutex
	return &RaftMetrics{
		ElectionsStarted:  rf.metrics.ElectionsStarted,
		ElectionsWon:      rf.metrics.ElectionsWon,
		AppendEntriesSent: rf.metrics.AppendEntriesSent,
		SnapshotsSent:     rf.metrics.SnapshotsSent,
		SnapshotsReceived: rf.metrics.SnapshotsReceived,
		LastElectionTime:  rf.metrics.LastElectionTime,
		LeaderChanges:     rf.metrics.LeaderChanges,
		TermChanges:       rf.metrics.TermChanges,
		CommittedEntries:  rf.metrics.CommittedEntries,
		AppliedEntries:    rf.metrics.AppliedEntries,
	}
}

// incrementMetric safely increments a metric counter
func (m *RaftMetrics) incrementMetric(counter *int64) {
	if m == nil {
		return
	}
	m.mu.Lock()
	*counter++
	m.mu.Unlock()
}

// GetState returns currentTerm and whether this server believes it is the leader.
func (rf *Raft) GetState() (int, bool) {
	rf.mu.RLock()
	defer rf.mu.RUnlock()
	return rf.currentTerm, rf.state == Leader
}

// GetLeaderId returns the current leader's id, or -1 if unknown
func (rf *Raft) GetLeaderId() int {
	rf.mu.RLock()
	defer rf.mu.RUnlock()
	return rf.leaderId
}

// GetRaftStateSize returns the size of the Raft state (for snapshotting)
func (rf *Raft) GetRaftStateSize() int {
	rf.mu.RLock()
	defer rf.mu.RUnlock()
	return rf.persister.RaftStateSize()
}
