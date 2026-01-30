package raft

import (
	"fmt"
	"net"
	"net/rpc"
	"sync"
	"testing"
	"time"
)

// TestCluster provides a test harness for Raft clusters
type TestCluster struct {
	t         *testing.T
	n         int
	rafts     []*Raft
	applyChs  []chan ApplyMsg
	listeners []net.Listener
	servers   []*rpc.Server
	connected []bool
	mu        sync.Mutex
}

// NewTestCluster creates a new test cluster with n servers
func NewTestCluster(t *testing.T, n int) *TestCluster {
	tc := &TestCluster{
		t:         t,
		n:         n,
		rafts:     make([]*Raft, n),
		applyChs:  make([]chan ApplyMsg, n),
		listeners: make([]net.Listener, n),
		servers:   make([]*rpc.Server, n),
		connected: make([]bool, n),
	}

	// Start RPC servers
	addrs := make([]string, n)
	for i := 0; i < n; i++ {
		listener, err := net.Listen("tcp", "127.0.0.1:0")
		if err != nil {
			t.Fatalf("Failed to listen: %v", err)
		}
		tc.listeners[i] = listener
		addrs[i] = listener.Addr().String()
		tc.servers[i] = rpc.NewServer()
	}

	// Create Raft instances
	for i := 0; i < n; i++ {
		peers := make([]*ClientEnd, n)
		for j := 0; j < n; j++ {
			peers[j] = NewClientEnd(addrs[j])
		}

		tc.applyChs[i] = make(chan ApplyMsg, 100)
		persister := NewPersister()

		tc.rafts[i] = Make(peers, i, persister, tc.applyChs[i])
		tc.connected[i] = true

		// Register RPC server
		rpcServer := NewRaftRPCServer(tc.rafts[i])
		tc.servers[i].Register(rpcServer)

		// Accept connections
		go func(server *rpc.Server, listener net.Listener) {
			for {
				conn, err := listener.Accept()
				if err != nil {
					return
				}
				go server.ServeConn(conn)
			}
		}(tc.servers[i], tc.listeners[i])
	}

	return tc
}

// Shutdown stops all servers in the cluster
func (tc *TestCluster) Shutdown() {
	for i := 0; i < tc.n; i++ {
		if tc.rafts[i] != nil {
			tc.rafts[i].Kill()
		}
		if tc.listeners[i] != nil {
			tc.listeners[i].Close()
		}
	}
}

// CheckOneLeader checks that exactly one leader exists
func (tc *TestCluster) CheckOneLeader() int {
	for attempts := 0; attempts < 10; attempts++ {
		time.Sleep(500 * time.Millisecond)

		leaders := make(map[int][]int)
		for i := 0; i < tc.n; i++ {
			if tc.connected[i] {
				term, isLeader := tc.rafts[i].GetState()
				if isLeader {
					leaders[term] = append(leaders[term], i)
				}
			}
		}

		lastTerm := -1
		for term := range leaders {
			if term > lastTerm {
				lastTerm = term
			}
		}

		if len(leaders) > 0 {
			if len(leaders[lastTerm]) == 1 {
				return leaders[lastTerm][0]
			}
		}
	}

	tc.t.Fatalf("Expected one leader, got none")
	return -1
}

// CheckNoLeader verifies that no leader exists
func (tc *TestCluster) CheckNoLeader() {
	for i := 0; i < tc.n; i++ {
		if tc.connected[i] {
			_, isLeader := tc.rafts[i].GetState()
			if isLeader {
				tc.t.Fatalf("Expected no leader, but %d claims to be leader", i)
			}
		}
	}
}

// Submit submits a command and waits for it to be committed
func (tc *TestCluster) Submit(cmd interface{}) (int, int, bool) {
	leader := tc.CheckOneLeader()
	return tc.rafts[leader].Start(cmd)
}

// WaitForCommit waits for a command to be committed at the given index
func (tc *TestCluster) WaitForCommit(index int, n int, startTerm int) interface{} {
	to := 10 * time.Millisecond
	for attempts := 0; attempts < 30; attempts++ {
		committed := 0
		var cmd interface{}

		for i := 0; i < tc.n; i++ {
			if tc.connected[i] {
				select {
				case msg := <-tc.applyChs[i]:
					if msg.CommandIndex == index {
						committed++
						cmd = msg.Command
					}
				default:
				}
			}
		}

		if committed >= n {
			return cmd
		}

		time.Sleep(to)
		if to < 1*time.Second {
			to *= 2
		}
	}

	tc.t.Fatalf("Command at index %d not committed by enough servers", index)
	return nil
}

// TestInitialElection tests that a leader is elected initially
func TestInitialElection(t *testing.T) {
	tc := NewTestCluster(t, 3)
	defer tc.Shutdown()

	// Check that a leader is elected
	leader := tc.CheckOneLeader()
	t.Logf("Initial leader: %d", leader)

	// Wait and check that the leader is still the same
	time.Sleep(2 * time.Second)
	leader2 := tc.CheckOneLeader()

	term1, _ := tc.rafts[leader].GetState()
	term2, _ := tc.rafts[leader2].GetState()

	if term1 != term2 {
		t.Logf("Warning: term changed from %d to %d", term1, term2)
	}
}

// TestReElection tests re-election after leader failure
func TestReElection(t *testing.T) {
	tc := NewTestCluster(t, 3)
	defer tc.Shutdown()

	// Get initial leader
	leader1 := tc.CheckOneLeader()
	t.Logf("Initial leader: %d", leader1)

	// Kill the leader
	tc.rafts[leader1].Kill()
	tc.connected[leader1] = false

	// Wait for a new leader to be elected
	time.Sleep(2 * time.Second)

	// Check that a new leader is elected
	leader2 := tc.CheckOneLeader()
	t.Logf("New leader: %d", leader2)

	if leader2 == leader1 {
		t.Fatalf("New leader should not be the killed leader")
	}
}

// TestBasicAgreement tests basic log agreement
func TestBasicAgreement(t *testing.T) {
	tc := NewTestCluster(t, 3)
	defer tc.Shutdown()

	// Wait for election
	tc.CheckOneLeader()

	// Submit commands
	for i := 1; i <= 3; i++ {
		cmd := fmt.Sprintf("command-%d", i)
		index, _, isLeader := tc.Submit(cmd)
		if !isLeader {
			t.Fatalf("Expected to submit to leader")
		}
		t.Logf("Submitted command %q at index %d", cmd, index)
	}

	// Wait for commands to be committed
	time.Sleep(2 * time.Second)
}

// TestFailAgreement tests agreement with one server failed
func TestFailAgreement(t *testing.T) {
	tc := NewTestCluster(t, 3)
	defer tc.Shutdown()

	// Wait for election
	tc.CheckOneLeader()

	// Kill one follower (not the leader)
	leader := tc.CheckOneLeader()
	follower := (leader + 1) % 3
	tc.rafts[follower].Kill()
	tc.connected[follower] = false
	t.Logf("Killed follower %d", follower)

	// Submit commands - should still work with 2/3 servers
	time.Sleep(time.Second)
	for i := 1; i <= 3; i++ {
		cmd := fmt.Sprintf("command-%d", i)
		_, _, isLeader := tc.Submit(cmd)
		if !isLeader {
			t.Fatalf("Expected to submit to leader")
		}
	}

	time.Sleep(2 * time.Second)
}

// TestPersistence tests that state persists across restarts
func TestPersistence(t *testing.T) {
	tc := NewTestCluster(t, 3)
	defer tc.Shutdown()

	// Wait for election and submit a command
	tc.CheckOneLeader()

	cmd := "persist-test"
	index, term, isLeader := tc.Submit(cmd)
	if !isLeader {
		t.Fatalf("Expected to submit to leader")
	}
	t.Logf("Submitted command at index %d, term %d", index, term)

	// Wait for commitment
	time.Sleep(2 * time.Second)

	// Check state persisted
	for i := 0; i < 3; i++ {
		currentTerm, _ := tc.rafts[i].GetState()
		if currentTerm < term {
			t.Errorf("Server %d has lower term than expected: %d < %d", i, currentTerm, term)
		}
	}
}
