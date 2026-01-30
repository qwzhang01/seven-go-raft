// Command raft-demo demonstrates a simple Raft cluster.
package main

import (
	"flag"
	"fmt"
	"log"
	"net"
	"net/rpc"
	"os"
	"os/signal"
	"strings"
	"syscall"
	"time"

	"github.com/raft-go/raft/raft"
)

func main() {
	// Parse command line flags
	id := flag.Int("id", 0, "This server's ID (0-indexed)")
	peers := flag.String("peers", "localhost:8000,localhost:8001,localhost:8002", "Comma-separated list of peer addresses")
	flag.Parse()

	// Parse peer addresses
	peerAddrs := strings.Split(*peers, ",")
	if *id < 0 || *id >= len(peerAddrs) {
		log.Fatalf("Invalid server ID: %d (must be 0-%d)", *id, len(peerAddrs)-1)
	}

	fmt.Printf("Starting Raft server %d at %s\n", *id, peerAddrs[*id])
	fmt.Printf("Peers: %v\n", peerAddrs)

	// Create persister
	persister := raft.NewPersister()

	// Create apply channel
	applyCh := make(chan raft.ApplyMsg, 100)

	// Create peer connections
	peerEnds := make([]*raft.ClientEnd, len(peerAddrs))
	for i, addr := range peerAddrs {
		peerEnds[i] = raft.NewClientEnd(strings.TrimSpace(addr))
	}

	// Create Raft instance
	rf := raft.Make(peerEnds, *id, persister, applyCh)

	// Start RPC server
	listener, err := net.Listen("tcp", peerAddrs[*id])
	if err != nil {
		log.Fatalf("Failed to listen on %s: %v", peerAddrs[*id], err)
	}
	defer listener.Close()

	rpcServer := rpc.NewServer()
	rpcServerWrapper := raft.NewRaftRPCServer(rf)
	if err := rpcServer.Register(rpcServerWrapper); err != nil {
		log.Fatalf("Failed to register RPC server: %v", err)
	}

	// Accept connections in background
	go func() {
		for {
			conn, err := listener.Accept()
			if err != nil {
				return
			}
			go rpcServer.ServeConn(conn)
		}
	}()

	// Handle apply messages
	go func() {
		for msg := range applyCh {
			if msg.CommandValid {
				fmt.Printf("[Server %d] Applied command at index %d: %v\n",
					*id, msg.CommandIndex, msg.Command)
			}
		}
	}()

	// Periodically print state
	go func() {
		for {
			time.Sleep(5 * time.Second)
			term, isLeader := rf.GetState()
			role := "Follower"
			if isLeader {
				role = "Leader"
			}
			fmt.Printf("[Server %d] Term: %d, Role: %s\n", *id, term, role)
		}
	}()

	// Wait for interrupt signal
	sigCh := make(chan os.Signal, 1)
	signal.Notify(sigCh, syscall.SIGINT, syscall.SIGTERM)
	<-sigCh

	fmt.Printf("\nShutting down server %d...\n", *id)
	rf.Kill()
}
