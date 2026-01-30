// Package raft provides a production-quality implementation of the Raft consensus algorithm.
//
// Raft is a consensus algorithm designed to be easy to understand.
// This implementation follows the Raft paper closely while providing
// practical features for real-world use.
//
// Basic usage:
//
//	peers := []*raft.ClientEnd{
//	    raft.NewClientEnd("localhost:8000"),
//	    raft.NewClientEnd("localhost:8001"),
//	    raft.NewClientEnd("localhost:8002"),
//	}
//
//	persister := raft.NewPersister()
//	applyCh := make(chan raft.ApplyMsg, 100)
//
//	rf := raft.Make(peers, 0, persister, applyCh)
//
//	// Submit a command
//	index, term, isLeader := rf.Start("my-command")
//
//	// Listen for applied commands
//	for msg := range applyCh {
//	    if msg.CommandValid {
//	        // Apply msg.Command to state machine
//	    }
//	}
//
// For more details, see the README.md file and the Raft paper:
// https://raft.github.io/raft.pdf
package raft
