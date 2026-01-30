package raft

import (
	"math/rand"
	"sync"
	"time"
)

// Thread-safe random number generator for election timeouts
var (
	randMu   sync.Mutex
	randSeed = rand.New(rand.NewSource(time.Now().UnixNano()))
)

// safeRandInt63n returns a thread-safe random int64 in [0, n)
func safeRandInt63n(n int64) int64 {
	randMu.Lock()
	defer randMu.Unlock()
	return randSeed.Int63n(n)
}

// startElectionTimer starts the election timer with a random timeout
func (rf *Raft) startElectionTimer() {
	timeout := rf.randomElectionTimeout()
	rf.electionTimer = time.AfterFunc(timeout, rf.electionTimeoutHandler)
}

// resetElectionTimer resets the election timer with a new random timeout
func (rf *Raft) resetElectionTimer() {
	if rf.electionTimer != nil {
		rf.electionTimer.Stop()
	}
	timeout := rf.randomElectionTimeout()
	rf.electionTimer = time.AfterFunc(timeout, rf.electionTimeoutHandler)
}

// stopElectionTimer stops the election timer
func (rf *Raft) stopElectionTimer() {
	if rf.electionTimer != nil {
		rf.electionTimer.Stop()
		rf.electionTimer = nil
	}
}

// randomElectionTimeout returns a random election timeout duration
// Uses thread-safe random number generator
func (rf *Raft) randomElectionTimeout() time.Duration {
	minMs := int64(rf.config.ElectionTimeoutMin / time.Millisecond)
	maxMs := int64(rf.config.ElectionTimeoutMax / time.Millisecond)
	if maxMs <= minMs {
		return rf.config.ElectionTimeoutMin
	}
	return time.Duration(minMs+safeRandInt63n(maxMs-minMs)) * time.Millisecond
}

// electionTimeoutHandler is called when the election timer expires
func (rf *Raft) electionTimeoutHandler() {
	rf.mu.Lock()
	defer rf.mu.Unlock()

	if rf.killed() {
		return
	}

	// Only start election if we are not the leader
	if rf.state != Leader {
		DPrintf("[%d] Election timeout, starting election for term %d", rf.me, rf.currentTerm+1)

		// Use Pre-Vote if enabled to prevent disruption from partitioned nodes
		if rf.config.PreVote {
			rf.startPreVote()
		} else {
			rf.startElection()
		}
	}
}

// startPreVote initiates the Pre-Vote phase (Raft dissertation section 9.6)
// This prevents a partitioned node from disrupting the cluster when it rejoins
// Must be called with rf.mu held
func (rf *Raft) startPreVote() {
	// Don't increment term yet - just check if we could win
	proposedTerm := rf.currentTerm + 1
	lastLogIndex, lastLogTerm := rf.getLastLogIndexAndTerm()
	me := rf.me
	numPeers := len(rf.peers)

	DPrintf("[%d] Starting Pre-Vote for term %d (lastLogIndex=%d, lastLogTerm=%d)",
		me, proposedTerm, lastLogIndex, lastLogTerm)

	// Reset election timer
	rf.resetElectionTimer()

	// Reset pre-vote grants
	rf.preVoteGranted = make(map[int]bool)
	rf.preVoteGranted[me] = true // Vote for self

	// Prepare Pre-Vote arguments (same as RequestVote but with PreVote flag)
	args := &RequestVoteArgs{
		Term:         proposedTerm,
		CandidateId:  me,
		LastLogIndex: lastLogIndex,
		LastLogTerm:  lastLogTerm,
		PreVote:      true,
	}

	var voteMu sync.Mutex
	preVotesReceived := 1 // Count self
	votesNeeded := numPeers/2 + 1
	preVotePassed := false

	// Send Pre-Vote RPCs to all other servers
	for i := range rf.peers {
		if i == me {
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

			// Check if we're still in the same term and not yet a candidate/leader
			if rf.currentTerm != proposedTerm-1 {
				return
			}

			// If reply term is higher, become follower
			// Note: For Pre-Vote, we shouldn't see higher terms unless there's a real leader
			if reply.Term > rf.currentTerm {
				DPrintf("[%d] Pre-Vote: Received higher term %d from %d, becoming follower",
					rf.me, reply.Term, server)
				rf.becomeFollower(reply.Term)
				return
			}

			if reply.VoteGranted {
				voteMu.Lock()
				preVotesReceived++
				votes := preVotesReceived
				alreadyPassed := preVotePassed
				if votes >= votesNeeded {
					preVotePassed = true
				}
				voteMu.Unlock()

				DPrintf("[%d] Pre-Vote: Received pre-vote from %d (total: %d/%d)",
					rf.me, server, votes, votesNeeded)

				// If we got enough pre-votes, start real election
				if votes >= votesNeeded && !alreadyPassed && rf.state == Follower {
					DPrintf("[%d] Pre-Vote passed for term %d with %d pre-votes, starting real election",
						rf.me, proposedTerm, votes)
					rf.startElection()
				}
			}
		}(i)
	}

	// Update metrics
	if rf.metrics != nil {
		rf.metrics.incrementMetric(&rf.metrics.ElectionsStarted)
	}
}

// startElection starts a new election
// Must be called with rf.mu held
func (rf *Raft) startElection() {
	// Transition to candidate state
	rf.state = Candidate
	rf.currentTerm++
	rf.votedFor = rf.me
	rf.leaderId = -1
	rf.persist()

	currentTerm := rf.currentTerm
	lastLogIndex, lastLogTerm := rf.getLastLogIndexAndTerm()
	me := rf.me
	numPeers := len(rf.peers)

	DPrintf("[%d] Starting election for term %d (lastLogIndex=%d, lastLogTerm=%d)",
		me, currentTerm, lastLogIndex, lastLogTerm)

	// Reset election timer for this election
	rf.resetElectionTimer()

	// Prepare RequestVote arguments
	args := &RequestVoteArgs{
		Term:         currentTerm,
		CandidateId:  me,
		LastLogIndex: lastLogIndex,
		LastLogTerm:  lastLogTerm,
	}

	// Count votes (start with 1 for self)
	// Use local counter protected by separate mutex for cleaner code
	var voteMu sync.Mutex
	votesReceived := 1
	votesNeeded := numPeers/2 + 1
	electionWon := false

	// Send RequestVote RPCs to all other servers
	for i := range rf.peers {
		if i == me {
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

			// Check if we're still a candidate in the same term
			if rf.state != Candidate || rf.currentTerm != currentTerm {
				return
			}

			// If reply term is higher, become follower
			if reply.Term > rf.currentTerm {
				DPrintf("[%d] Received higher term %d from %d, becoming follower",
					rf.me, reply.Term, server)
				rf.becomeFollower(reply.Term)
				return
			}

			if reply.VoteGranted {
				voteMu.Lock()
				votesReceived++
				votes := votesReceived
				alreadyWon := electionWon
				if votes >= votesNeeded {
					electionWon = true
				}
				voteMu.Unlock()

				DPrintf("[%d] Received vote from %d (total: %d/%d)",
					rf.me, server, votes, votesNeeded)

				// Check if we have enough votes to become leader
				// Only become leader once
				if votes >= votesNeeded && !alreadyWon && rf.state == Candidate && rf.currentTerm == currentTerm {
					DPrintf("[%d] Won election for term %d with %d votes",
						rf.me, currentTerm, votes)
					rf.becomeLeader()
				}
			}
		}(i)
	}
}

// becomeFollower transitions to follower state
// Must be called with rf.mu held
func (rf *Raft) becomeFollower(term int) {
	DPrintf("[%d] Becoming follower for term %d (was %s in term %d)",
		rf.me, term, rf.state, rf.currentTerm)

	rf.state = Follower
	rf.currentTerm = term
	rf.votedFor = -1
	rf.leaderId = -1
	rf.persist()

	// Stop heartbeat timer if we were leader
	if rf.heartbeatTimer != nil {
		rf.heartbeatTimer.Stop()
	}

	rf.resetElectionTimer()
}

// becomeLeader transitions to leader state
// Must be called with rf.mu held
func (rf *Raft) becomeLeader() {
	// Double-check we're still a candidate (prevents race condition)
	if rf.state != Candidate {
		DPrintf("[%d] becomeLeader called but state is %s, ignoring", rf.me, rf.state)
		return
	}

	DPrintf("[%d] Becoming leader for term %d", rf.me, rf.currentTerm)

	rf.state = Leader
	rf.leaderId = rf.me

	// Stop election timer
	rf.stopElectionTimer()

	// Initialize leader state
	lastLogIndex := rf.getLastLogIndex()
	numPeers := len(rf.peers)
	rf.nextIndex = make([]int, numPeers)
	rf.matchIndex = make([]int, numPeers)

	for i := 0; i < numPeers; i++ {
		rf.nextIndex[i] = lastLogIndex + 1
		rf.matchIndex[i] = 0
	}
	rf.matchIndex[rf.me] = lastLogIndex

	// Initialize last contact times for Check Quorum
	now := time.Now()
	rf.lastContact = make(map[int]time.Time)
	for i := 0; i < numPeers; i++ {
		rf.lastContact[i] = now
	}

	// Update metrics
	if rf.metrics != nil {
		rf.metrics.incrementMetric(&rf.metrics.ElectionsWon)
		rf.metrics.mu.Lock()
		rf.metrics.LastElectionTime = now
		rf.metrics.mu.Unlock()
	}

	// Start heartbeat immediately
	rf.broadcastHeartbeat()

	// Start periodic heartbeat timer
	rf.startHeartbeatTimer()

	// Start Check Quorum timer if enabled
	if rf.config.CheckQuorum {
		rf.startQuorumCheckTimer()
	}
}

// startQuorumCheckTimer starts the periodic quorum check timer
// Must be called with rf.mu held
func (rf *Raft) startQuorumCheckTimer() {
	if rf.quorumCheckTimer != nil {
		rf.quorumCheckTimer.Stop()
	}
	// Check quorum at election timeout interval
	rf.quorumCheckTimer = time.AfterFunc(rf.config.ElectionTimeoutMax, rf.quorumCheckHandler)
}

// quorumCheckHandler verifies the leader still has quorum
func (rf *Raft) quorumCheckHandler() {
	rf.mu.Lock()
	defer rf.mu.Unlock()

	if rf.killed() || rf.state != Leader {
		return
	}

	if !rf.config.CheckQuorum {
		return
	}

	// Count peers we've heard from recently (within election timeout)
	now := time.Now()
	activeCount := 1 // Count self
	threshold := rf.config.ElectionTimeoutMax

	for i := range rf.peers {
		if i == rf.me {
			continue
		}
		if lastContact, ok := rf.lastContact[i]; ok {
			if now.Sub(lastContact) < threshold {
				activeCount++
			}
		}
	}

	// Check if we still have majority
	majority := len(rf.peers)/2 + 1
	if activeCount < majority {
		DPrintf("[%d] Check Quorum failed: only %d/%d peers active, stepping down",
			rf.me, activeCount, len(rf.peers))
		rf.becomeFollower(rf.currentTerm)
		return
	}

	DPrintf("[%d] Check Quorum passed: %d/%d peers active",
		rf.me, activeCount, len(rf.peers))

	// Schedule next check
	rf.startQuorumCheckTimer()
}

// startHeartbeatTimer starts the periodic heartbeat timer
func (rf *Raft) startHeartbeatTimer() {
	if rf.heartbeatTimer != nil {
		rf.heartbeatTimer.Stop()
	}
	rf.heartbeatTimer = time.AfterFunc(rf.config.HeartbeatInterval, rf.heartbeatTimeoutHandler)
}

// heartbeatTimeoutHandler is called when the heartbeat timer expires
func (rf *Raft) heartbeatTimeoutHandler() {
	rf.mu.Lock()
	defer rf.mu.Unlock()

	if rf.killed() || rf.state != Leader {
		return
	}

	rf.broadcastHeartbeat()
	rf.startHeartbeatTimer()
}

// broadcastHeartbeat sends heartbeat/AppendEntries to all peers
// Must be called with rf.mu held
func (rf *Raft) broadcastHeartbeat() {
	if rf.state != Leader {
		return
	}

	currentTerm := rf.currentTerm

	for i := range rf.peers {
		if i == rf.me {
			continue
		}

		go rf.sendLogEntries(i, currentTerm)
	}
}

// sendLogEntries sends AppendEntries or InstallSnapshot to a peer
func (rf *Raft) sendLogEntries(server int, term int) {
	rf.mu.Lock()

	if rf.state != Leader || rf.currentTerm != term {
		rf.mu.Unlock()
		return
	}

	// Safety check for nextIndex bounds
	if server < 0 || server >= len(rf.nextIndex) {
		rf.mu.Unlock()
		return
	}

	// Check if we need to send a snapshot
	if rf.nextIndex[server] <= rf.snapshotIndex {
		rf.sendSnapshotToPeer(server, term)
		rf.mu.Unlock()
		return
	}

	prevLogIndex := rf.nextIndex[server] - 1
	prevLogTerm := rf.getLogTerm(prevLogIndex)

	// Safety check: if prevLogTerm is invalid, something is wrong
	if prevLogIndex > 0 && prevLogTerm == -1 {
		DPrintf("[%d] Warning: invalid prevLogTerm for server %d, nextIndex=%d, snapshotIndex=%d",
			rf.me, server, rf.nextIndex[server], rf.snapshotIndex)
		// Try to recover by sending snapshot
		if rf.snapshotIndex > 0 {
			rf.nextIndex[server] = rf.snapshotIndex
			rf.sendSnapshotToPeer(server, term)
			rf.mu.Unlock()
			return
		}
	}

	// Build entries slice
	entries := make([]LogEntry, 0)
	startIndex := rf.toLogIndex(rf.nextIndex[server])
	if startIndex >= 0 && startIndex < len(rf.log) {
		endIndex := min(startIndex+rf.config.MaxLogEntriesPerRequest, len(rf.log))
		if endIndex > startIndex {
			entries = make([]LogEntry, endIndex-startIndex)
			copy(entries, rf.log[startIndex:endIndex])
		}
	}

	args := &AppendEntriesArgs{
		Term:         term,
		LeaderId:     rf.me,
		PrevLogIndex: prevLogIndex,
		PrevLogTerm:  prevLogTerm,
		Entries:      entries,
		LeaderCommit: rf.commitIndex,
	}

	rf.mu.Unlock()

	reply := &AppendEntriesReply{}
	ok := rf.sendAppendEntries(server, args, reply)

	if !ok {
		return
	}

	rf.mu.Lock()
	defer rf.mu.Unlock()

	// Check if we're still leader in the same term
	if rf.state != Leader || rf.currentTerm != term {
		return
	}

	if reply.Term > rf.currentTerm {
		rf.becomeFollower(reply.Term)
		return
	}

	if reply.Success {
		// Update nextIndex and matchIndex for this server
		newMatchIndex := args.PrevLogIndex + len(args.Entries)
		if newMatchIndex > rf.matchIndex[server] {
			rf.matchIndex[server] = newMatchIndex
		}
		rf.nextIndex[server] = rf.matchIndex[server] + 1

		// Update last contact time for Check Quorum
		rf.lastContact[server] = time.Now()

		// Try to advance commit index
		rf.advanceCommitIndex()
	} else {
		// AppendEntries failed due to log inconsistency
		// Use fast backtracking if available
		oldNextIndex := rf.nextIndex[server]
		newNextIndex := oldNextIndex

		if reply.ConflictTerm != -1 {
			// Leader has the conflicting term - find the last entry with that term
			found := false
			for i := len(rf.log) - 1; i >= 0; i-- {
				if rf.log[i].Term == reply.ConflictTerm {
					newNextIndex = rf.toRaftIndex(i) + 1
					found = true
					break
				}
			}
			if !found {
				// Leader doesn't have the conflicting term
				newNextIndex = reply.ConflictIndex
			}
		} else if reply.ConflictIndex != -1 {
			newNextIndex = reply.ConflictIndex
		} else {
			// Fallback: decrement nextIndex
			newNextIndex = max(1, oldNextIndex-1)
		}

		// Ensure nextIndex doesn't go below snapshotIndex + 1
		if newNextIndex <= rf.snapshotIndex {
			newNextIndex = rf.snapshotIndex + 1
		}

		// Only update if it actually decreased (prevent oscillation)
		if newNextIndex < oldNextIndex {
			rf.nextIndex[server] = newNextIndex
		} else {
			// Decrement by at least 1 to make progress
			rf.nextIndex[server] = max(rf.snapshotIndex+1, oldNextIndex-1)
		}

		DPrintf("[%d] AppendEntries to %d failed, nextIndex: %d -> %d",
			rf.me, server, oldNextIndex, rf.nextIndex[server])
	}
}

// sendSnapshotToPeer sends a snapshot to a peer
// Must be called with rf.mu held (will unlock during RPC)
func (rf *Raft) sendSnapshotToPeer(server int, term int) {
	args := &InstallSnapshotArgs{
		Term:              term,
		LeaderId:          rf.me,
		LastIncludedIndex: rf.snapshotIndex,
		LastIncludedTerm:  rf.snapshotTerm,
		Data:              rf.persister.ReadSnapshot(),
	}

	rf.mu.Unlock()

	reply := &InstallSnapshotReply{}
	ok := rf.sendInstallSnapshot(server, args, reply)

	rf.mu.Lock()

	if !ok {
		return
	}

	if rf.state != Leader || rf.currentTerm != term {
		return
	}

	if reply.Term > rf.currentTerm {
		rf.becomeFollower(reply.Term)
		return
	}

	// Update nextIndex and matchIndex
	if args.LastIncludedIndex > rf.matchIndex[server] {
		rf.matchIndex[server] = args.LastIncludedIndex
	}
	rf.nextIndex[server] = rf.matchIndex[server] + 1
}

// advanceCommitIndex checks if commitIndex can be advanced
// Must be called with rf.mu held
func (rf *Raft) advanceCommitIndex() {
	if rf.state != Leader {
		return
	}

	// Find the highest N such that:
	// - N > commitIndex
	// - A majority of matchIndex[i] >= N
	// - log[N].term == currentTerm

	for n := rf.getLastLogIndex(); n > rf.commitIndex; n-- {
		if rf.getLogTerm(n) != rf.currentTerm {
			continue
		}

		// Count how many servers have this entry
		count := 1 // Count self
		for i := range rf.peers {
			if i != rf.me && rf.matchIndex[i] >= n {
				count++
			}
		}

		// Check for majority
		if count > len(rf.peers)/2 {
			DPrintf("[%d] Advancing commit index from %d to %d",
				rf.me, rf.commitIndex, n)
			rf.commitIndex = n
			rf.applyCond.Signal()
			break
		}
	}
}
