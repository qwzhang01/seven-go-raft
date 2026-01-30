package raft

import "time"

// RequestVoteArgs is the RPC arguments structure for RequestVote RPC
type RequestVoteArgs struct {
	Term         int  // candidate's term
	CandidateId  int  // candidate requesting vote
	LastLogIndex int  // index of candidate's last log entry
	LastLogTerm  int  // term of candidate's last log entry
	PreVote      bool // true if this is a Pre-Vote request (doesn't increment term)
}

// RequestVoteReply is the RPC reply structure for RequestVote RPC
type RequestVoteReply struct {
	Term        int  // currentTerm, for candidate to update itself
	VoteGranted bool // true means candidate received vote
}

// AppendEntriesArgs is the RPC arguments structure for AppendEntries RPC
type AppendEntriesArgs struct {
	Term         int        // leader's term
	LeaderId     int        // so follower can redirect clients
	PrevLogIndex int        // index of log entry immediately preceding new ones
	PrevLogTerm  int        // term of prevLogIndex entry
	Entries      []LogEntry // log entries to store (empty for heartbeat)
	LeaderCommit int        // leader's commitIndex
}

// AppendEntriesReply is the RPC reply structure for AppendEntries RPC
type AppendEntriesReply struct {
	Term    int  // currentTerm, for leader to update itself
	Success bool // true if follower contained entry matching prevLogIndex and prevLogTerm

	// For fast log backtracking (optimization from the paper)
	// If Success is false, these help the leader find the correct nextIndex quickly
	ConflictTerm  int // term of the conflicting entry
	ConflictIndex int // first index of the conflicting term
}

// InstallSnapshotArgs is the RPC arguments structure for InstallSnapshot RPC
type InstallSnapshotArgs struct {
	Term              int    // leader's term
	LeaderId          int    // so follower can redirect clients
	LastIncludedIndex int    // the snapshot replaces all entries up through and including this index
	LastIncludedTerm  int    // term of lastIncludedIndex
	Data              []byte // raw bytes of the snapshot chunk
}

// InstallSnapshotReply is the RPC reply structure for InstallSnapshot RPC
type InstallSnapshotReply struct {
	Term int // currentTerm, for leader to update itself
}

// RequestVote RPC handler
// Invoked by candidates to gather votes (§5.2)
// Also handles Pre-Vote requests (Raft dissertation §9.6)
func (rf *Raft) RequestVote(args *RequestVoteArgs, reply *RequestVoteReply) {
	rf.mu.Lock()
	defer rf.mu.Unlock()

	DPrintf("[%d] Received RequestVote from %d: term=%d, lastLogIndex=%d, lastLogTerm=%d, preVote=%v",
		rf.me, args.CandidateId, args.Term, args.LastLogIndex, args.LastLogTerm, args.PreVote)

	reply.Term = rf.currentTerm
	reply.VoteGranted = false

	// Handle Pre-Vote differently
	if args.PreVote {
		// For Pre-Vote, we grant the vote if:
		// 1. The candidate's term is >= our current term
		// 2. We haven't heard from a leader recently (no valid heartbeat)
		// 3. The candidate's log is at least as up-to-date as ours

		// Check if candidate's term is too old
		if args.Term < rf.currentTerm {
			DPrintf("[%d] Rejecting pre-vote for %d: old term (%d < %d)",
				rf.me, args.CandidateId, args.Term, rf.currentTerm)
			return
		}

		// Check if we've heard from a leader recently
		// If we have a valid leader and received a heartbeat recently, reject the pre-vote
		if rf.state == Follower && rf.leaderId != -1 {
			timeSinceHeartbeat := time.Since(rf.lastHeartbeat)
			if timeSinceHeartbeat < rf.config.ElectionTimeoutMin {
				DPrintf("[%d] Rejecting pre-vote for %d: heard from leader %d %v ago",
					rf.me, args.CandidateId, rf.leaderId, timeSinceHeartbeat)
				return
			}
		}

		// Check log freshness
		lastLogIndex, lastLogTerm := rf.getLastLogIndexAndTerm()
		logOk := args.LastLogTerm > lastLogTerm ||
			(args.LastLogTerm == lastLogTerm && args.LastLogIndex >= lastLogIndex)

		if logOk {
			DPrintf("[%d] Granting pre-vote to %d for term %d",
				rf.me, args.CandidateId, args.Term)
			reply.VoteGranted = true
		} else {
			DPrintf("[%d] Rejecting pre-vote for %d: log not up-to-date (our: %d@%d, theirs: %d@%d)",
				rf.me, args.CandidateId, lastLogIndex, lastLogTerm, args.LastLogIndex, args.LastLogTerm)
		}
		return
	}

	// Regular vote handling (non Pre-Vote)

	// Reply false if term < currentTerm (§5.1)
	if args.Term < rf.currentTerm {
		DPrintf("[%d] Rejecting vote for %d: old term (%d < %d)",
			rf.me, args.CandidateId, args.Term, rf.currentTerm)
		return
	}

	// If RPC request contains term T > currentTerm:
	// set currentTerm = T, convert to follower (§5.1)
	if args.Term > rf.currentTerm {
		rf.becomeFollower(args.Term)
	}

	// If votedFor is null or candidateId, and candidate's log is at
	// least as up-to-date as receiver's log, grant vote (§5.2, §5.4)
	if rf.votedFor == -1 || rf.votedFor == args.CandidateId {
		// Check if candidate's log is at least as up-to-date as ours
		lastLogIndex, lastLogTerm := rf.getLastLogIndexAndTerm()

		// Raft determines which of two logs is more up-to-date by comparing
		// the index and term of the last entries in the logs.
		// If the logs have last entries with different terms, then the log
		// with the later term is more up-to-date.
		// If the logs end with the same term, then whichever log is longer
		// is more up-to-date.
		logOk := args.LastLogTerm > lastLogTerm ||
			(args.LastLogTerm == lastLogTerm && args.LastLogIndex >= lastLogIndex)

		if logOk {
			DPrintf("[%d] Granting vote to %d for term %d",
				rf.me, args.CandidateId, args.Term)
			reply.VoteGranted = true
			rf.votedFor = args.CandidateId
			rf.persist()
			rf.resetElectionTimer()
		} else {
			DPrintf("[%d] Rejecting vote for %d: log not up-to-date (our: %d@%d, theirs: %d@%d)",
				rf.me, args.CandidateId, lastLogIndex, lastLogTerm, args.LastLogIndex, args.LastLogTerm)
		}
	} else {
		DPrintf("[%d] Rejecting vote for %d: already voted for %d",
			rf.me, args.CandidateId, rf.votedFor)
	}

	reply.Term = rf.currentTerm
}

// AppendEntries RPC handler
// Invoked by leader to replicate log entries (§5.3); also used as heartbeat (§5.2)
func (rf *Raft) AppendEntries(args *AppendEntriesArgs, reply *AppendEntriesReply) {
	rf.mu.Lock()
	defer rf.mu.Unlock()

	DPrintf("[%d] Received AppendEntries from %d: term=%d, prevLogIndex=%d, prevLogTerm=%d, entries=%d, leaderCommit=%d",
		rf.me, args.LeaderId, args.Term, args.PrevLogIndex, args.PrevLogTerm, len(args.Entries), args.LeaderCommit)

	reply.Term = rf.currentTerm
	reply.Success = false
	reply.ConflictTerm = -1
	reply.ConflictIndex = -1

	// Reply false if term < currentTerm (§5.1)
	if args.Term < rf.currentTerm {
		DPrintf("[%d] Rejecting AppendEntries from %d: old term (%d < %d)",
			rf.me, args.LeaderId, args.Term, rf.currentTerm)
		return
	}

	// Valid AppendEntries from current or newer leader
	rf.resetElectionTimer()
	rf.lastHeartbeat = time.Now() // Update heartbeat timestamp for Pre-Vote

	// If RPC request contains term T > currentTerm:
	// set currentTerm = T, convert to follower (§5.1)
	if args.Term > rf.currentTerm {
		rf.becomeFollower(args.Term)
	} else if rf.state == Candidate {
		// If AppendEntries received from current leader while candidate, become follower
		rf.state = Follower
	}

	rf.leaderId = args.LeaderId
	reply.Term = rf.currentTerm

	// Check if log contains an entry at prevLogIndex whose term matches prevLogTerm
	// Reply false if log doesn't contain an entry at prevLogIndex (§5.3)
	if args.PrevLogIndex > rf.getLastLogIndex() {
		reply.ConflictIndex = rf.getLastLogIndex() + 1
		DPrintf("[%d] Rejecting AppendEntries: log too short (prevLogIndex=%d, lastIndex=%d)",
			rf.me, args.PrevLogIndex, rf.getLastLogIndex())
		return
	}

	// Check for snapshot boundary
	if args.PrevLogIndex < rf.snapshotIndex {
		// The leader is behind our snapshot
		reply.ConflictIndex = rf.snapshotIndex + 1
		DPrintf("[%d] Rejecting AppendEntries: prevLogIndex=%d < snapshotIndex=%d",
			rf.me, args.PrevLogIndex, rf.snapshotIndex)
		return
	}

	// Check if terms match at prevLogIndex
	if args.PrevLogIndex > rf.snapshotIndex {
		prevLogTerm := rf.getLogTerm(args.PrevLogIndex)
		if prevLogTerm != args.PrevLogTerm {
			// Find the first index of the conflicting term for fast backtracking
			reply.ConflictTerm = prevLogTerm
			for i := args.PrevLogIndex; i > rf.snapshotIndex; i-- {
				if rf.getLogTerm(i-1) != prevLogTerm {
					reply.ConflictIndex = i
					break
				}
				if i == rf.snapshotIndex+1 {
					reply.ConflictIndex = i
				}
			}
			DPrintf("[%d] Rejecting AppendEntries: term mismatch at %d (expected %d, got %d)",
				rf.me, args.PrevLogIndex, args.PrevLogTerm, prevLogTerm)
			return
		}
	} else if args.PrevLogIndex == rf.snapshotIndex && args.PrevLogTerm != rf.snapshotTerm {
		// prevLogIndex equals snapshotIndex but terms don't match
		reply.ConflictIndex = rf.snapshotIndex
		DPrintf("[%d] Rejecting AppendEntries: snapshot term mismatch", rf.me)
		return
	}

	// If an existing entry conflicts with a new one (same index but different terms),
	// delete the existing entry and all that follow it (§5.3)
	// Append any new entries not already in the log
	for i, entry := range args.Entries {
		entryIndex := args.PrevLogIndex + 1 + i
		if entryIndex <= rf.snapshotIndex {
			continue // Skip entries already in snapshot
		}

		logIndex := rf.toLogIndex(entryIndex)
		if logIndex < len(rf.log) {
			if rf.log[logIndex].Term != entry.Term {
				// Conflict: delete this and all following entries
				rf.log = rf.log[:logIndex]
				rf.log = append(rf.log, entry)
			}
			// else: entry already exists with same term, skip
		} else {
			// Append new entry
			rf.log = append(rf.log, entry)
		}
	}

	// Update commit index if leader's commit is higher
	if args.LeaderCommit > rf.commitIndex {
		// Set commitIndex = min(leaderCommit, index of last new entry)
		lastNewIndex := args.PrevLogIndex + len(args.Entries)
		rf.commitIndex = min(args.LeaderCommit, lastNewIndex)
		rf.applyCond.Signal()
	}

	rf.persist()
	reply.Success = true

	DPrintf("[%d] AppendEntries success: commitIndex=%d, lastLogIndex=%d",
		rf.me, rf.commitIndex, rf.getLastLogIndex())
}

// InstallSnapshot RPC handler
// Invoked by leader to send chunks of a snapshot to a follower
func (rf *Raft) InstallSnapshot(args *InstallSnapshotArgs, reply *InstallSnapshotReply) {
	rf.mu.Lock()
	defer rf.mu.Unlock()

	DPrintf("[%d] Received InstallSnapshot from %d: term=%d, lastIncludedIndex=%d, lastIncludedTerm=%d",
		rf.me, args.LeaderId, args.Term, args.LastIncludedIndex, args.LastIncludedTerm)

	reply.Term = rf.currentTerm

	// Reply immediately if term < currentTerm
	if args.Term < rf.currentTerm {
		return
	}

	if args.Term > rf.currentTerm {
		rf.becomeFollower(args.Term)
	} else if rf.state == Candidate {
		rf.state = Follower
	}

	rf.resetElectionTimer()
	rf.leaderId = args.LeaderId
	reply.Term = rf.currentTerm

	// Ignore if we already have a newer snapshot
	if args.LastIncludedIndex <= rf.snapshotIndex {
		DPrintf("[%d] Ignoring stale snapshot (lastIncludedIndex=%d <= snapshotIndex=%d)",
			rf.me, args.LastIncludedIndex, rf.snapshotIndex)
		return
	}

	// Ignore if this snapshot is not more recent than what we've already applied
	if args.LastIncludedIndex <= rf.lastApplied {
		DPrintf("[%d] Ignoring snapshot already applied (lastIncludedIndex=%d <= lastApplied=%d)",
			rf.me, args.LastIncludedIndex, rf.lastApplied)
		return
	}

	// If existing log entry has same index and term as snapshot's last included entry,
	// retain log entries following it
	if args.LastIncludedIndex < rf.getLastLogIndex() &&
		rf.getLogTerm(args.LastIncludedIndex) == args.LastIncludedTerm {
		// Discard entries before the snapshot
		rf.log = rf.log[rf.toLogIndex(args.LastIncludedIndex)+1:]
	} else {
		// Discard the entire log
		rf.log = make([]LogEntry, 0)
	}

	// Update snapshot metadata
	rf.snapshotIndex = args.LastIncludedIndex
	rf.snapshotTerm = args.LastIncludedTerm

	// Update commit and apply indices
	if rf.commitIndex < args.LastIncludedIndex {
		rf.commitIndex = args.LastIncludedIndex
	}
	if rf.lastApplied < args.LastIncludedIndex {
		rf.lastApplied = args.LastIncludedIndex
	}

	// Persist state and snapshot
	rf.persistWithSnapshot(args.Data)

	// Prepare snapshot message to send to applyCh
	// CRITICAL: Send synchronously to maintain ordering with regular log entries
	// The applyCh consumer must handle both CommandValid and SnapshotValid messages
	snapshotMsg := ApplyMsg{
		SnapshotValid: true,
		Snapshot:      args.Data,
		SnapshotTerm:  args.LastIncludedTerm,
		SnapshotIndex: args.LastIncludedIndex,
	}

	// Try non-blocking send first, fall back to async if channel is full
	select {
	case rf.applyCh <- snapshotMsg:
		DPrintf("[%d] Sent snapshot to applyCh synchronously", rf.me)
	default:
		// Channel is full, use goroutine to prevent blocking RPC
		// This is safe because lastApplied is already updated
		go func() {
			rf.applyCh <- snapshotMsg
		}()
		DPrintf("[%d] Queued snapshot to applyCh asynchronously", rf.me)
	}

	DPrintf("[%d] Installed snapshot: snapshotIndex=%d, snapshotTerm=%d",
		rf.me, rf.snapshotIndex, rf.snapshotTerm)
}

// sendRequestVote sends a RequestVote RPC to a server
// Returns true if the RPC was successful
func (rf *Raft) sendRequestVote(server int, args *RequestVoteArgs, reply *RequestVoteReply) bool {
	ok := rf.peers[server].Call("RaftRPCServer.RequestVote", args, reply)
	return ok
}

// sendAppendEntries sends an AppendEntries RPC to a server
// Returns true if the RPC was successful
func (rf *Raft) sendAppendEntries(server int, args *AppendEntriesArgs, reply *AppendEntriesReply) bool {
	ok := rf.peers[server].Call("RaftRPCServer.AppendEntries", args, reply)
	return ok
}

// sendInstallSnapshot sends an InstallSnapshot RPC to a server
// Returns true if the RPC was successful
func (rf *Raft) sendInstallSnapshot(server int, args *InstallSnapshotArgs, reply *InstallSnapshotReply) bool {
	ok := rf.peers[server].Call("RaftRPCServer.InstallSnapshot", args, reply)
	return ok
}
