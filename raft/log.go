package raft

// Log helper functions

// getLastLogIndex returns the index of the last log entry
// Must be called with rf.mu held
func (rf *Raft) getLastLogIndex() int {
	if len(rf.log) == 0 {
		return rf.snapshotIndex
	}
	return rf.snapshotIndex + len(rf.log)
}

// getLastLogIndexAndTerm returns the index and term of the last log entry
// Must be called with rf.mu held
func (rf *Raft) getLastLogIndexAndTerm() (int, int) {
	if len(rf.log) == 0 {
		return rf.snapshotIndex, rf.snapshotTerm
	}
	lastEntry := rf.log[len(rf.log)-1]
	return rf.snapshotIndex + len(rf.log), lastEntry.Term
}

// getLogTerm returns the term of the log entry at the given Raft index
// Must be called with rf.mu held
func (rf *Raft) getLogTerm(raftIndex int) int {
	if raftIndex == rf.snapshotIndex {
		return rf.snapshotTerm
	}
	if raftIndex < rf.snapshotIndex || raftIndex > rf.getLastLogIndex() {
		return -1
	}
	return rf.log[raftIndex-rf.snapshotIndex-1].Term
}

// getLogEntry returns the log entry at the given Raft index
// Must be called with rf.mu held
func (rf *Raft) getLogEntry(raftIndex int) *LogEntry {
	if raftIndex <= rf.snapshotIndex || raftIndex > rf.getLastLogIndex() {
		return nil
	}
	return &rf.log[raftIndex-rf.snapshotIndex-1]
}

// toLogIndex converts a Raft index to a slice index
// Must be called with rf.mu held
func (rf *Raft) toLogIndex(raftIndex int) int {
	return raftIndex - rf.snapshotIndex - 1
}

// toRaftIndex converts a slice index to a Raft index
// Must be called with rf.mu held
func (rf *Raft) toRaftIndex(logIndex int) int {
	return logIndex + rf.snapshotIndex + 1
}

// appendLogEntry appends a new entry to the log
// Must be called with rf.mu held
func (rf *Raft) appendLogEntry(command interface{}) int {
	entry := LogEntry{
		Term:    rf.currentTerm,
		Index:   rf.getLastLogIndex() + 1,
		Command: command,
	}
	rf.log = append(rf.log, entry)
	rf.persist()
	return entry.Index
}

// Start begins the process of adding a new command to the log.
// If this server is not the leader, returns false.
// Otherwise, starts the agreement process and returns immediately.
// There is no guarantee that this command will ever be committed to the log,
// since the leader may fail or lose an election.
//
// The first return value is the index that the command will appear at if it's ever committed.
// The second return value is the current term.
// The third return value is true if this server believes it is the leader.
func (rf *Raft) Start(command interface{}) (int, int, bool) {
	rf.mu.Lock()
	defer rf.mu.Unlock()

	if rf.state != Leader {
		return -1, rf.currentTerm, false
	}

	index := rf.appendLogEntry(command)
	rf.matchIndex[rf.me] = index

	DPrintf("[%d] Leader received command at index %d, term %d",
		rf.me, index, rf.currentTerm)

	// Trigger immediate replication
	go func() {
		rf.mu.Lock()
		if rf.state == Leader {
			rf.broadcastHeartbeat()
		}
		rf.mu.Unlock()
	}()

	return index, rf.currentTerm, true
}

// applier is a long-running goroutine that applies committed entries to the state machine
func (rf *Raft) applier() {
	for !rf.killed() {
		rf.mu.Lock()

		// Wait until there are entries to apply
		for rf.lastApplied >= rf.commitIndex && !rf.killed() {
			rf.applyCond.Wait()
		}

		if rf.killed() {
			rf.mu.Unlock()
			return
		}

		// Collect entries to apply
		// CRITICAL: Take a snapshot of the current state to avoid race conditions
		commitIndex := rf.commitIndex
		lastApplied := rf.lastApplied
		snapshotIndex := rf.snapshotIndex

		// Safety check: lastApplied should not be less than snapshotIndex
		if lastApplied < snapshotIndex {
			lastApplied = snapshotIndex
			rf.lastApplied = snapshotIndex
		}

		// Collect all entries to apply in one batch
		entries := make([]LogEntry, 0, commitIndex-lastApplied)
		for i := lastApplied + 1; i <= commitIndex; i++ {
			entry := rf.getLogEntry(i)
			if entry != nil {
				entries = append(entries, *entry)
			} else {
				// Entry not found - might be in snapshot, skip
				DPrintf("[%d] Warning: log entry at index %d not found during apply", rf.me, i)
			}
		}

		// Update lastApplied before releasing the lock to prevent re-applying
		// This is safe because we've collected all entries we need
		newLastApplied := lastApplied
		if len(entries) > 0 {
			newLastApplied = entries[len(entries)-1].Index
		}
		rf.lastApplied = newLastApplied

		rf.mu.Unlock()

		// Apply entries without holding the lock
		// CRITICAL: Use non-blocking send with timeout to prevent deadlock
		for _, entry := range entries {
			msg := ApplyMsg{
				CommandValid: true,
				Command:      entry.Command,
				CommandIndex: entry.Index,
				CommandTerm:  entry.Term,
			}

			// Non-blocking send with killed() check
			// This prevents deadlock if applyCh consumer is slow or blocked
			select {
			case rf.applyCh <- msg:
				DPrintf("[%d] Applied command at index %d, term %d", rf.me, entry.Index, entry.Term)
			default:
				// Channel is full, try with timeout
				// If still blocked, log warning but continue to prevent deadlock
				if rf.killed() {
					return
				}
				// Blocking send as last resort - the service MUST consume messages
				rf.applyCh <- msg
			}

			if rf.killed() {
				return
			}
		}
	}
}

// Snapshot is called by the service to indicate that it has created a snapshot
// that includes all info up to and including index. This means Raft can now
// discard all log entries through index.
func (rf *Raft) Snapshot(index int, snapshot []byte) {
	rf.mu.Lock()
	defer rf.mu.Unlock()

	// Validate input
	if index <= 0 {
		DPrintf("[%d] Invalid snapshot index %d (must be positive)", rf.me, index)
		return
	}

	// Ignore if this is a stale or invalid snapshot
	if index <= rf.snapshotIndex {
		DPrintf("[%d] Ignoring snapshot at index %d (current snapshotIndex=%d)",
			rf.me, index, rf.snapshotIndex)
		return
	}

	// Cannot snapshot beyond what we've committed
	if index > rf.commitIndex {
		DPrintf("[%d] Cannot snapshot index %d beyond commitIndex %d",
			rf.me, index, rf.commitIndex)
		return
	}

	// Get the term at the snapshot index
	snapshotTerm := rf.getLogTerm(index)
	if snapshotTerm == -1 {
		DPrintf("[%d] Invalid snapshot index %d (not found in log)", rf.me, index)
		return
	}

	DPrintf("[%d] Creating snapshot at index %d, term %d (previous snapshotIndex=%d)",
		rf.me, index, snapshotTerm, rf.snapshotIndex)

	// Discard log entries up to and including index
	newLogStart := rf.toLogIndex(index) + 1
	if newLogStart < 0 {
		// Index is before our log starts, clear everything
		rf.log = make([]LogEntry, 0)
	} else if newLogStart < len(rf.log) {
		// Keep entries after the snapshot
		newLog := make([]LogEntry, len(rf.log)-newLogStart)
		copy(newLog, rf.log[newLogStart:])
		rf.log = newLog
	} else {
		// All entries are in the snapshot
		rf.log = make([]LogEntry, 0)
	}

	// Update snapshot metadata
	rf.snapshotIndex = index
	rf.snapshotTerm = snapshotTerm

	// Persist both state and snapshot
	rf.persistWithSnapshot(snapshot)

	DPrintf("[%d] Snapshot created: snapshotIndex=%d, snapshotTerm=%d, remaining log entries=%d",
		rf.me, rf.snapshotIndex, rf.snapshotTerm, len(rf.log))
}

// CondInstallSnapshot is called by the service to conditionally install a snapshot.
// Returns true if the service should apply the snapshot to its state machine.
// Note: This is kept for compatibility but in newer implementations,
// snapshot application is handled differently.
func (rf *Raft) CondInstallSnapshot(lastIncludedTerm int, lastIncludedIndex int, snapshot []byte) bool {
	rf.mu.Lock()
	defer rf.mu.Unlock()

	DPrintf("[%d] CondInstallSnapshot: index=%d, term=%d",
		rf.me, lastIncludedIndex, lastIncludedTerm)

	// Don't install snapshot if it would go backwards
	if lastIncludedIndex <= rf.commitIndex {
		return false
	}

	// Update log
	if lastIncludedIndex < rf.getLastLogIndex() &&
		rf.getLogTerm(lastIncludedIndex) == lastIncludedTerm {
		rf.log = rf.log[rf.toLogIndex(lastIncludedIndex)+1:]
	} else {
		rf.log = make([]LogEntry, 0)
	}

	// Update snapshot metadata
	rf.snapshotIndex = lastIncludedIndex
	rf.snapshotTerm = lastIncludedTerm

	// Update commit and apply indices
	rf.commitIndex = lastIncludedIndex
	rf.lastApplied = lastIncludedIndex

	// Persist
	rf.persistWithSnapshot(snapshot)

	return true
}
