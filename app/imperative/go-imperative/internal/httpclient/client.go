package httpclient

import (
	"context"
	"io"
	"net/http"
	"time"
)

type HttpClient struct {
	client        *http.Client
	retryAttempts int
}

func NewHttpClient(timeoutMs int, maxConns int, retryAttempts int) *HttpClient {
	transport := &http.Transport{
		MaxIdleConns:        1024,
		MaxIdleConnsPerHost: maxConns,
		MaxConnsPerHost:     maxConns * 2, // Allow more concurrent connections
		IdleConnTimeout:     90 * time.Second,
		DisableKeepAlives:   false, // Enable keep-alive
		DisableCompression:  true,  // Disable compression for faster processing
	}

	return &HttpClient{
		client: &http.Client{
			Transport: transport,
			Timeout:   time.Duration(timeoutMs) * time.Millisecond,
		},
		retryAttempts: retryAttempts,
	}
}

func (c *HttpClient) CallWithRetry(ctx context.Context, url string) bool {
	for attempt := 0; attempt <= c.retryAttempts; attempt++ {
		req, err := http.NewRequestWithContext(ctx, "GET", url, nil)
		if err != nil {
			if attempt < c.retryAttempts {
				time.Sleep(50 * time.Millisecond) // Shorter backoff
				continue
			}
			return false
		}

		resp, err := c.client.Do(req)
		if err != nil {
			if attempt < c.retryAttempts {
				time.Sleep(50 * time.Millisecond) // Shorter backoff
				continue
			}
			return false
		}

		// Quick check and discard body
		success := resp.StatusCode >= 200 && resp.StatusCode < 300
		io.Copy(io.Discard, resp.Body)
		resp.Body.Close()

		if success {
			return true
		}

		if attempt < c.retryAttempts {
			time.Sleep(50 * time.Millisecond) // Shorter backoff
		}
	}

	return false
}
