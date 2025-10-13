import http from 'k6/http';
import { check, sleep } from 'k6';
import { Rate, Trend, Counter } from 'k6/metrics';

// Custom metrics
const errorRate = new Rate('errors');
const processingDuration = new Trend('processing_duration');
const eventsProcessed = new Counter('events_processed');
const throughputMetric = new Trend('throughput');

export let options = {
  scenarios: {
    ramping_load: {
      executor: 'ramping-vus',
      startVUs: 1,
      stages: [
        { duration: '15s', target: 3 },   // Warm-up
        { duration: '1m', target: 5 },    // Medium load
        { duration: '30s', target: 8 },   // High load
        { duration: '15s', target: 10 },  // Stress
        { duration: '15s', target: 0 },   // Cool-down
      ],
      gracefulRampDown: '10s',
    },
  },
  thresholds: {
    'http_req_duration': ['p(95)<30000', 'p(99)<60000'],  // Local: P95 < 30s, P99 < 60s
    'http_req_failed': ['rate<0.10'],  // Local: Taxa de erro < 10%
    'errors': ['rate<0.10'],
  },
};

const SERVICE_URL = __ENV.SERVICE_URL;
const SCENARIO = __ENV.SCENARIO || 'medium';
const DOWNSTREAM_URL = __ENV.DOWNSTREAM_URL || 'http://slow-io:8080/slow';

// Test scenarios - adjusted for local Docker environment
const SCENARIOS = {
  small: { 
    events: 100, 
    batch_size: 10, 
    delay_ms: 50,
    description: 'Low volume'
  },
  medium: { 
    events: 250, 
    batch_size: 25, 
    delay_ms: 50,
    description: 'Medium volume'
  },
  large: { 
    events: 500, 
    batch_size: 50, 
    delay_ms: 30,
    description: 'High volume'
  },
  xlarge: { 
    events: 1000, 
    batch_size: 100, 
    delay_ms: 20,
    description: 'Very high volume'
  },
  xxlarge: { 
    events: 2000, 
    batch_size: 200, 
    delay_ms: 10,
    description: 'Extreme volume'
  },
};

export function setup() {
  const config = SCENARIOS[SCENARIO];
  console.log(`Running LOCAL scenario: ${SCENARIO} (${config.description})`);
  console.log(`  Events: ${config.events}`);
  console.log(`  Batch size: ${config.batch_size}`);
  console.log(`  Delay: ${config.delay_ms}ms`);
  console.log(`  Target: ${SERVICE_URL}`);
  console.log(`  Downstream: ${DOWNSTREAM_URL}`);
  return config;
}

export default function (data) {
  const config = data || SCENARIOS[SCENARIO];
  
  const payload = JSON.stringify({
    count: config.events,
    batch: config.batch_size,
    io_delay_ms: config.delay_ms,
    downstream_url: DOWNSTREAM_URL
  });

  const params = {
    headers: { 'Content-Type': 'application/json' },
    timeout: '120s',  // Shorter timeout for local tests
  };

  const startTime = Date.now();
  const res = http.post(`${SERVICE_URL}/process`, payload, params);
  const duration = Date.now() - startTime;

  const success = check(res, {
    'status is 200': (r) => r.status === 200,
    'has valid response': (r) => {
      try {
        const body = JSON.parse(r.body);
        return body.events_per_sec !== undefined && body.duration_ms !== undefined;
      } catch (e) {
        return false;
      }
    },
    'response time OK': (r) => r.timings.duration < 60000,  // Local: 60s threshold
  });

  if (success && res.status === 200) {
    try {
      const body = JSON.parse(res.body);
      processingDuration.add(body.duration_ms);
      eventsProcessed.add(config.events);
      throughputMetric.add(body.events_per_sec);
    } catch (e) {
      console.error(`Failed to parse response: ${e.message}`);
    }
  } else {
    console.error(`Request failed: ${res.status} ${res.body ? res.body.substring(0, 200) : 'No body'}`);
  }

  errorRate.add(!success);
  
  // Variable sleep between requests (0.5-2 seconds for local)
  sleep(Math.random() * 1.5 + 0.5);
}

export function teardown(data) {
  console.log(`Local test completed for scenario: ${SCENARIO}`);
}

