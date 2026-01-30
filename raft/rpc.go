package raft

import (
	"errors"
	"net"
	"net/rpc"
	"sync"
	"time"
)

// RPC timeout constants
const (
	RPCDialTimeout = 500 * time.Millisecond
	RPCCallTimeout = 1 * time.Second
)

// ErrRPCTimeout is returned when an RPC call times out
var ErrRPCTimeout = errors.New("rpc call timeout")

// ClientEnd represents an RPC client end point
type ClientEnd struct {
	addr   string
	client *rpc.Client
	mu     sync.Mutex
	closed bool
}

// NewClientEnd creates a new ClientEnd
func NewClientEnd(addr string) *ClientEnd {
	return &ClientEnd{
		addr:   addr,
		closed: false,
	}
}

// Call invokes a named function, waits for it to complete, and returns its error status.
// Returns false if the network fails or server is unreachable.
// Implements timeout and proper connection management.
func (e *ClientEnd) Call(svcMeth string, args interface{}, reply interface{}) bool {
	e.mu.Lock()

	if e.closed {
		e.mu.Unlock()
		return false
	}

	// Try to connect if not connected
	if e.client == nil {
		// Use dialer with timeout
		conn, err := net.DialTimeout("tcp", e.addr, RPCDialTimeout)
		if err != nil {
			e.mu.Unlock()
			return false
		}
		e.client = rpc.NewClient(conn)
	}

	client := e.client
	e.mu.Unlock()

	// Make the RPC call with timeout
	call := client.Go(svcMeth, args, reply, nil)

	select {
	case <-call.Done:
		if call.Error != nil {
			// Connection might be broken, close and retry next time
			e.mu.Lock()
			if e.client == client {
				e.client.Close()
				e.client = nil
			}
			e.mu.Unlock()
			return false
		}
		return true

	case <-time.After(RPCCallTimeout):
		// Timeout - mark connection as broken
		e.mu.Lock()
		if e.client == client {
			e.client.Close()
			e.client = nil
		}
		e.mu.Unlock()
		return false
	}
}

// Close closes the RPC connection
func (e *ClientEnd) Close() {
	e.mu.Lock()
	defer e.mu.Unlock()

	e.closed = true
	if e.client != nil {
		e.client.Close()
		e.client = nil
	}
}

// GetAddr returns the address of this client end
func (e *ClientEnd) GetAddr() string {
	return e.addr
}

// IsConnected returns true if the client is connected
func (e *ClientEnd) IsConnected() bool {
	e.mu.Lock()
	defer e.mu.Unlock()
	return e.client != nil && !e.closed
}

// RaftRPCServer wraps a Raft instance to expose RPC methods
type RaftRPCServer struct {
	rf *Raft
}

// NewRaftRPCServer creates a new RaftRPCServer
func NewRaftRPCServer(rf *Raft) *RaftRPCServer {
	return &RaftRPCServer{rf: rf}
}

// RequestVote is the RPC handler for RequestVote
func (s *RaftRPCServer) RequestVote(args *RequestVoteArgs, reply *RequestVoteReply) error {
	s.rf.RequestVote(args, reply)
	return nil
}

// AppendEntries is the RPC handler for AppendEntries
func (s *RaftRPCServer) AppendEntries(args *AppendEntriesArgs, reply *AppendEntriesReply) error {
	s.rf.AppendEntries(args, reply)
	return nil
}

// InstallSnapshot is the RPC handler for InstallSnapshot
func (s *RaftRPCServer) InstallSnapshot(args *InstallSnapshotArgs, reply *InstallSnapshotReply) error {
	s.rf.InstallSnapshot(args, reply)
	return nil
}
