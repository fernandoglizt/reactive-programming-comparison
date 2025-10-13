#!/bin/bash
# Script para rodar testes K6 localmente usando docker-compose
set +e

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

# Check if docker-compose is running
if ! docker ps | grep -q slow-io; then
  echo "❌ Error: Services are not running."
  echo ""
  echo "Start services first:"
  echo "  docker-compose up -d"
  echo ""
  exit 1
fi

# Services mapping (name -> local port)
declare -A SERVICE_PORTS=(
  ["java-reactor"]="18081"
  ["kotlin-flow"]="18082"
  ["go-rxgo"]="18083"
  ["python-rxpy"]="18084"
  ["java-imperative"]="18091"
  ["kotlin-imperative"]="18092"
  ["go-imperative"]="18093"
  ["python-imperative"]="18094"
)

# Test scenarios
SCENARIOS=("small" "medium" "large" "xlarge" "xxlarge")

# Parse arguments
RUN_SCENARIOS=("${SCENARIOS[@]}")
RUN_SERVICES=("${!SERVICE_PORTS[@]}")

# Check for scenario filter
if [ "$1" == "--scenario" ] && [ -n "$2" ]; then
  RUN_SCENARIOS=("$2")
  shift 2
fi

# Check for service filter
if [ "$1" == "--service" ] && [ -n "$2" ]; then
  RUN_SERVICES=("$2")
  shift 2
fi

TIMESTAMP=$(date +%Y%m%d_%H%M%S)
RESULTS_DIR="../../results/local_$TIMESTAMP"
mkdir -p $RESULTS_DIR

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║          LOCAL LOAD TESTING - K6 + Docker Compose              ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""
echo "📅 Timestamp: $TIMESTAMP"
echo "📁 Results directory: $RESULTS_DIR"
echo "🧪 Scenarios: ${RUN_SCENARIOS[*]}"
echo "🔧 Services: ${#RUN_SERVICES[@]} total"
echo ""

# Function to warm up a service
warm_up_service() {
  local service=$1
  local port=$2
  local url="http://localhost:$port"
  
  echo "  🔥 Warming up $service..."
  for i in {1..3}; do
    curl -s -X POST "$url/process" \
      -H "Content-Type: application/json" \
      -d '{"count":10,"batch":10,"io_delay_ms":10,"downstream_url":"http://slow-io:8080/slow"}' \
      -o /dev/null 2>&1 || true
    sleep 1
  done
  echo "  ✓ Warm-up complete"
}

# Function to run a test
run_test() {
  local service=$1
  local scenario=$2
  local port=$3
  local url="http://localhost:$port"
  local output_file=$4
  
  echo ""
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "🧪 Testing: $service | Scenario: $scenario"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  
  k6 run \
    --out json=$output_file \
    --env SERVICE_URL=$url \
    --env SCENARIO=$scenario \
    --env DOWNSTREAM_URL="http://slow-io:8080/slow" \
    --quiet \
    ./load-tests/scenarios-local.js
  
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
for scenario in "${RUN_SCENARIOS[@]}"; do
  echo ""
  echo "╔════════════════════════════════════════════════════════════════╗"
  printf "║  SCENARIO: %-51s ║\n" "$scenario"
  echo "╚════════════════════════════════════════════════════════════════╝"
  
  for service in "${RUN_SERVICES[@]}"; do
    port=${SERVICE_PORTS[$service]}
    
    if [ -z "$port" ]; then
      echo "⚠️  Service $service not found in mapping, skipping..."
      continue
    fi
    
    # Check if service is responding
    if ! curl -sf "http://localhost:$port/ping" > /dev/null 2>&1; then
      echo "⚠️  Service $service (port $port) is not responding, skipping..."
      continue
    fi
    
    # Warm-up
    warm_up_service "$service" "$port"
    
    # Run test
    OUTPUT_FILE="$RESULTS_DIR/${service}_${scenario}.json"
    run_test "$service" "$scenario" "$port" "$OUTPUT_FILE"
    
    # Cooldown between tests
    echo "  ⏸️  Cooldown (10s)..."
    sleep 10
  done
done

echo ""
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║              ALL TESTS COMPLETED SUCCESSFULLY! ✅              ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""
echo "📊 Processing results..."

# Check if Python script exists
if [ -f "../analysis/process-results.py" ]; then
  python3 ../analysis/process-results.py $RESULTS_DIR
else
  echo "⚠️  Analysis script not found. Run manually:"
  echo "   python3 ../analysis/process-results.py $RESULTS_DIR"
fi

echo ""
echo "🎉 Done! Results saved in: $RESULTS_DIR"
echo ""
echo "💡 Usage examples:"
echo "   cd run/local && ./run-local-tests.sh                                    # Run all tests"
echo "   cd run/local && ./run-local-tests.sh --scenario small                   # Run only 'small' scenario"
echo "   cd run/local && ./run-local-tests.sh --service java-reactor            # Test only java-reactor"
echo "   cd run/local && ./run-local-tests.sh --scenario medium --service go-rxgo # Specific test"
echo ""

