// Command raft-client provides a simple CLI to interact with the Raft cluster.
package main

import (
	"bufio"
	"flag"
	"fmt"
	"os"
	"strings"

	"github.com/raft-go/raft/raft"
)

func main() {
	peers := flag.String("peers", "localhost:8000,localhost:8001,localhost:8002", "Comma-separated list of peer addresses")
	flag.Parse()

	peerAddrs := strings.Split(*peers, ",")

	fmt.Println("Raft Client - Interactive Mode")
	fmt.Println("Commands:")
	fmt.Println("  submit <command>  - Submit a command to the leader")
	fmt.Println("  status            - Check cluster status")
	fmt.Println("  quit              - Exit")
	fmt.Println()

	// Create peer connections
	peerEnds := make([]*raft.ClientEnd, len(peerAddrs))
	for i, addr := range peerAddrs {
		peerEnds[i] = raft.NewClientEnd(strings.TrimSpace(addr))
	}

	scanner := bufio.NewScanner(os.Stdin)
	for {
		fmt.Print("> ")
		if !scanner.Scan() {
			break
		}

		line := strings.TrimSpace(scanner.Text())
		if line == "" {
			continue
		}

		parts := strings.SplitN(line, " ", 2)
		cmd := parts[0]

		switch cmd {
		case "submit":
			if len(parts) < 2 {
				fmt.Println("Usage: submit <command>")
				continue
			}
			fmt.Printf("Submitting: %s\n", parts[1])
			fmt.Println("Note: In a real implementation, this would submit to the leader")

		case "status":
			fmt.Println("Checking cluster status...")
			for i, addr := range peerAddrs {
				fmt.Printf("  Server %d (%s): ", i, addr)
				// In a real implementation, we would make an RPC to check status
				fmt.Println("unknown (RPC not implemented in demo)")
			}

		case "quit", "exit":
			fmt.Println("Goodbye!")
			return

		default:
			fmt.Printf("Unknown command: %s\n", cmd)
		}
	}
}
