package api_test

import (
	"bufio"
	"context"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/use-assay/assay/internal/temporal"
)

// TestEventsStreamSurvivesServerWriteTimeout holds a stream open past the
// server's WriteTimeout and then sends an event. Before the handler lifted its
// write deadline, the server closed the connection when the timeout expired and
// the event was never delivered.
func TestEventsStreamSurvivesServerWriteTimeout(t *testing.T) {
	srv := newEventsServer(10)
	ts := httptest.NewUnstartedServer(srv.Handler())
	ts.Config.WriteTimeout = 300 * time.Millisecond
	ts.Start()
	defer ts.Close()

	req, err := http.NewRequestWithContext(context.Background(), http.MethodGet, ts.URL+"/api/v1/events?asset="+testAsset, nil)
	if err != nil {
		t.Fatalf("request: %v", err)
	}
	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		t.Fatalf("connect: %v", err)
	}
	defer func() { _ = resp.Body.Close() }()

	lines := make(chan string)
	go func() {
		sc := bufio.NewScanner(resp.Body)
		for sc.Scan() {
			lines <- sc.Text()
		}
		close(lines)
	}()

	select {
	case line := <-lines:
		if !strings.HasPrefix(line, ": connected") {
			t.Fatalf("first line = %q, want the connected comment", line)
		}
	case <-time.After(2 * time.Second):
		t.Fatal("no initial comment")
	}

	time.Sleep(2 * ts.Config.WriteTimeout)
	srv.BroadcastEventForTest(testAsset, temporal.Transition{State: temporal.Valid})

	deadline := time.After(2 * time.Second)
	for {
		select {
		case line, ok := <-lines:
			if !ok {
				t.Fatal("stream closed after the write timeout; the event was lost")
			}
			if strings.HasPrefix(line, "data: ") {
				return
			}
		case <-deadline:
			t.Fatal("no event received after the write timeout")
		}
	}
}
