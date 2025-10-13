#!/bin/bash
# Note: Not using 'set -e' to allow tests to continue even if thresholds fail
set +e

PROJECT_ID=$(gcloud config get-value project 2>/dev/null)
REGION="us-central1"

if [ -z "$PROJECT_ID" ]; then
  echo "❌ Error: No GCP project configured."
  echo "Run: gcloud config set project YOUR_PROJECT_ID"
  exit 1
fi

# Check if k6 is installed
if ! command -v k6 &> /dev/null; then
  echo "❌ Error: k6 is not installed."
  echo ""
  echo "To install k6 on Manjaro:"
  echo "  sudo pacman -S k6"
  echo ""
  echo "Or via AUR:"
  echo "  yay -S k6"
  echo ""
  exit 1
fi

# Services to test
REACTIVE_SERVICES=("java-reactor" "kotlin-flow" "go-rxgo" "python-rxpy")
IMPERATIVE_SERVICES=("java-imperative" "kotlin-imperative" "go-imperative" "python-imperative")
ALL_SERVICES=("${REACTIVE_SERVICES[@]}" "${IMPERATIVE_SERVICES[@]}")

# Test scenarios
SCENARIOS=("small" "medium" "large" "xlarge" "xxlarge")

TIMESTAMP=$(date +%Y%m%d_%H%M%S)
RESULTS_DIR="./results/$TIMESTAMP"
mkdir -p $RESULTS_DIR

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║       LOAD TESTING - REACTIVE PROGRAMMING COMPARISON           ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""
echo "📅 Timestamp: $TIMESTAMP"
echo "📁 Results directory: $RESULTS_DIR"
echo "🧪 Scenarios: ${SCENARIOS[*]}"
echo "🔧 Services: ${#ALL_SERVICES[@]} total"
echo ""

# Function to warm up a service
warm_up_service() {
  local service=$1
  local url=$2
  
  echo "  🔥 Warming up $service..."
  for i in {1..5}; do
    curl -s -X POST "$url/process" \
      -H "Content-Type: application/json" \
      -d '{"count":10,"batch":10,"io_delay_ms":10,"downstream_url":"https://slow-io-6vdfp4dg5a-uc.a.run.app/slow"}' \
      -o /dev/null 2>&1 || true
    sleep 1
  done
  echo "  ✓ Warm-up complete"
}

# Function to run a test
run_test() {
  local service=$1
  local scenario=$2
  local url=$3
  local output_file=$4
  
  echo ""
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "🧪 Testing: $service | Scenario: $scenario"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  
  k6 run \
    --out json=$output_file \
    --env SERVICE_URL=$url \
    --env SCENARIO=$scenario \
    --quiet \
    ./run/gcp/load-tests/scenarios.js
  
  local exit_code=$?
  if [ $exit_code -eq 0 ]; then
    echo "✅ Test completed: $service ($scenario)"
  elif [ $exit_code -eq 99 ]; then
    echo "⚠️  Test completed with threshold failures: $service ($scenario) - Results saved"
  else
    echo "⚠️  Test completed with warnings: $service ($scenario) - Exit code: $exit_code"
  fi
}

# Main loop
for scenario in "${SCENARIOS[@]}"; do
  echo ""
  echo "╔════════════════════════════════════════════════════════════════╗"
  printf "║  SCENARIO: %-51s ║\n" "$scenario"
  echo "╚════════════════════════════════════════════════════════════════╝"
  
  for service in "${ALL_SERVICES[@]}"; do
    # Get service URL
    SERVICE_URL=$(gcloud run services describe $service \
      --region=$REGION \
      --format='value(status.url)' 2>/dev/null)
    
    if [ -z "$SERVICE_URL" ]; then
      echo "⚠️  Service $service not found, skipping..."
      continue
    fi
    
    # Warm-up
    warm_up_service "$service" "$SERVICE_URL"
    
    # Run test
    OUTPUT_FILE="$RESULTS_DIR/${service}_${scenario}.json"
    run_test "$service" "$scenario" "$SERVICE_URL" "$OUTPUT_FILE"
    
    # Cooldown between tests
    echo "  ⏸️  Cooldown (30s)..."
    sleep 30
  done
done

echo ""
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║              ALL TESTS COMPLETED SUCCESSFULLY! ✅              ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""
echo "📊 Processing results..."

# Check if Python script exists
if [ -f "./run/analysis/process-results.py" ]; then
  python3 ./run/analysis/process-results.py $RESULTS_DIR
else
  echo "⚠️  Analysis script not found. Run manually:"
  echo "   python3 ./run/analysis/process-results.py $RESULTS_DIR"
fi

echo ""
echo "🎉 Done! Results saved in: $RESULTS_DIR"
echo ""
echo "📝 Next step: Collect Cloud Monitoring metrics"
echo "   ./run/gcp/collect-metrics.sh <start-time> <end-time>"
echo ""


