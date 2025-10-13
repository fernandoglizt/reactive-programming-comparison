#!/bin/bash
set -e

PROJECT_ID=$(gcloud config get-value project 2>/dev/null)
REGION="us-central1"

if [ -z "$PROJECT_ID" ]; then
  echo "❌ Error: No GCP project configured."
  echo "Run: gcloud config set project YOUR_PROJECT_ID"
  exit 1
fi

# Check arguments
if [ $# -lt 2 ]; then
  echo "Usage: $0 <start-time> <end-time>"
  echo ""
  echo "Example:"
  echo "  $0 '2025-01-10T10:00:00Z' '2025-01-10T18:00:00Z'"
  echo ""
  echo "Time format: RFC 3339 (YYYY-MM-DDTHH:MM:SSZ)"
  echo ""
  echo "To get current time in UTC:"
  echo "  date -u +'%Y-%m-%dT%H:%M:%SZ'"
  echo ""
  exit 1
fi

START_TIME=$1
END_TIME=$2

ALL_SERVICES=(
  "java-reactor" "java-imperative"
  "kotlin-flow" "kotlin-imperative"
  "go-rxgo" "go-imperative"
  "python-rxpy" "python-imperative"
  "slow-io"
)

TIMESTAMP=$(date +%Y%m%d_%H%M%S)
METRICS_DIR="./metrics/$TIMESTAMP"
mkdir -p $METRICS_DIR

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║          COLLECTING CLOUD MONITORING METRICS                   ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""
echo "📋 Configuration:"
echo "   Project: $PROJECT_ID"
echo "   Region: $REGION"
echo "   Period: $START_TIME → $END_TIME"
echo "   Output: $METRICS_DIR"
echo ""

# Get access token
ACCESS_TOKEN=$(gcloud auth print-access-token)
BASE_URL="https://monitoring.googleapis.com/v3/projects/$PROJECT_ID/timeSeries"

TOTAL=${#ALL_SERVICES[@]}
CURRENT=0

# Function to get metrics via API
get_metrics() {
  local service=$1
  local metric_type=$2
  local output_file=$3
  local metric_name=$4
  
  local filter="resource.type=\"cloud_run_revision\" AND resource.labels.service_name=\"$service\" AND metric.type=\"$metric_type\""
  local url="${BASE_URL}?filter=${filter// /%20}&interval.endTime=${END_TIME}&interval.startTime=${START_TIME}"
  
  local response=$(curl -s -H "Authorization: Bearer $ACCESS_TOKEN" "$url")
  
  if echo "$response" | grep -q '"timeSeries"'; then
    echo "$response" > "$output_file"
    echo "   ✅ $metric_name data collected"
  else
    echo "   ⚠️  No $metric_name data"
    echo "{}" > "$output_file"
  fi
}

for service in "${ALL_SERVICES[@]}"; do
  CURRENT=$((CURRENT + 1))
  
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "[$CURRENT/$TOTAL] 📈 Collecting metrics for: $service"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  
  # CPU Utilization
  echo "   → CPU utilization..."
  get_metrics "$service" "run.googleapis.com/container/cpu/utilizations" "$METRICS_DIR/${service}_cpu.json" "CPU"
  
  # Memory Utilization
  echo "   → Memory utilization..."
  get_metrics "$service" "run.googleapis.com/container/memory/utilizations" "$METRICS_DIR/${service}_memory.json" "Memory"
  
  # Request Latencies
  echo "   → Request latencies..."
  get_metrics "$service" "run.googleapis.com/request_latencies" "$METRICS_DIR/${service}_latency.json" "Latency"
  
  # Request Count
  echo "   → Request count..."
  get_metrics "$service" "run.googleapis.com/request_count" "$METRICS_DIR/${service}_requests.json" "Requests"
  
  echo "   ✅ $service metrics collection completed"
done

echo ""
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║         METRICS COLLECTION COMPLETED SUCCESSFULLY! ✅          ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""
echo "📊 Metrics saved in: $METRICS_DIR"
echo ""
echo "📝 Next step: Analyze results"
echo "   python3 ./run/analysis/analyze-gcp-metrics.py $METRICS_DIR"
echo ""



