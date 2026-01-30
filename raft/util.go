package raft

import (
	"log"
	"os"
)

// Debug flag - set to true for verbose logging
const Debug = false

var debugLogger = log.New(os.Stdout, "[RAFT] ", log.Ltime|log.Lmicroseconds)

// DPrintf prints debug messages if Debug is true
func DPrintf(format string, a ...interface{}) {
	if Debug {
		debugLogger.Printf(format, a...)
	}
}

// min returns the minimum of two integers
func min(a, b int) int {
	if a < b {
		return a
	}
	return b
}

// max returns the maximum of two integers
func max(a, b int) int {
	if a > b {
		return a
	}
	return b
}
