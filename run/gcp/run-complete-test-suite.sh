#!/bin/bash

# ================================================================================
# COMPLETE TEST SUITE - 3 FULL BATTERIES
# ================================================================================
# Executes 3 complete test batteries sequentially
# Each battery includes: build, deploy, load tests, and metrics collection
# Results are saved in separate timestamped directories
# ================================================================================

set -e  # Exit on any error

# Configuration
PROJECT_ID="reactive-comparison-2025"
REGION="us-central1"
TOTAL_BATTERIES=3
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_battery() {
    echo -e "${PURPLE}[BATTERY $1]${NC} $2"
}

log_step() {
    echo -e "${CYAN}[STEP]${NC} $1"
}

# Function to get current timestamp
get_timestamp() {
    date +"%Y%m%d_%H%M%S"
}

# Function to estimate remaining time
estimate_time() {
    local battery=$1
    local remaining=$((TOTAL_BATTERIES - battery + 1))
    local estimated_minutes=$((remaining * 45))  # ~45 minutes per battery
    local hours=$((estimated_minutes / 60))
    local minutes=$((estimated_minutes % 60))
    
    if [ $hours -gt 0 ]; then
        echo "${hours}h ${minutes}m"
    else
        echo "${minutes}m"
    fi
}

# Function to run a complete battery
run_battery() {
    local battery_num=$1
    local start_time=$(date +%s)
    local timestamp=$(get_timestamp)
    local results_dir="results/${timestamp}"
    
    log_battery $battery_num "Starting complete test battery"
    log_info "Results will be saved in: $results_dir"
    
    # Step 1: Build and push images
    log_step "Building and pushing Docker images..."
    cd "$PROJECT_ROOT"
    if ! ./run/gcp/build-and-push.sh > "build-${timestamp}.log" 2>&1; then
        log_error "Build and push failed for battery $battery_num"
        return 1
    fi
    log_success "Docker images built and pushed"
    
    # Step 2: Deploy to Cloud Run
    log_step "Deploying services to Cloud Run..."
    if ! ./run/gcp/deploy.sh > "deploy-${timestamp}.log" 2>&1; then
        log_error "Deployment failed for battery $battery_num"
        return 1
    fi
    log_success "Services deployed to Cloud Run"
    
    # Step 3: Wait for services to be ready
    log_step "Waiting for services to be ready..."
    sleep 30
    if ! ./run/gcp/check-health.sh > "health-${timestamp}.log" 2>&1; then
        log_warning "Some services may not be fully ready, continuing anyway..."
    fi
    
    # Step 4: Run load tests
    log_step "Running load tests..."
    if ! ./run/gcp/run-load-tests.sh > "load-tests-${timestamp}.log" 2>&1; then
        log_error "Load tests failed for battery $battery_num"
        return 1
    fi
    
    # Step 5: Collect metrics
    log_step "Collecting Cloud Monitoring metrics..."
    local test_start_time=$(date -d "10 minutes ago" -u +"%Y-%m-%dT%H:%M:%SZ")
    local test_end_time=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
    
    if ! ./run/gcp/collect-metrics.sh "$test_start_time" "$test_end_time" > "metrics-${timestamp}.log" 2>&1; then
        log_warning "Metrics collection failed for battery $battery_num, continuing..."
    fi
    
    # Step 6: Analyze results
    log_step "Analyzing results..."
    if ! python3 run/analysis/analyze-gcp-metrics.py "./metrics/${timestamp}/" >> "metrics-${timestamp}.log" 2>&1; then
        log_warning "Metrics analysis failed for battery $battery_num"
    fi
    
    local end_time=$(date +%s)
    local duration=$((end_time - start_time))
    local duration_min=$((duration / 60))
    local duration_sec=$((duration % 60))
    
    log_success "Battery $battery_num completed in ${duration_min}m ${duration_sec}s"
    log_info "Results saved in: $results_dir"
    
    return 0
}

# Function to cleanup temporary files
cleanup_temp_files() {
    local timestamp=$1
    log_info "Cleaning up temporary files for battery with timestamp $timestamp"
    rm -f "$PROJECT_ROOT/build-${timestamp}.log"
    rm -f "$PROJECT_ROOT/deploy-${timestamp}.log"
    rm -f "$PROJECT_ROOT/health-${timestamp}.log"
    rm -f "$PROJECT_ROOT/load-tests-${timestamp}.log"
    rm -f "$PROJECT_ROOT/metrics-${timestamp}.log"
}

# Main execution
main() {
    local overall_start_time=$(date +%s)
    local overall_start_timestamp=$(get_timestamp)
    
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║              COMPLETE TEST SUITE - 3 BATTERIES 🚀             ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""
    log_info "Project: $PROJECT_ID"
    log_info "Region: $REGION"
    log_info "Total batteries: $TOTAL_BATTERIES"
    log_info "Estimated total time: $(estimate_time 1)"
    log_info "Start time: $(date)"
    echo ""
    
    # Change to project root
    cd "$PROJECT_ROOT"
    
    # Track results
    local successful_batteries=0
    local failed_batteries=0
    local battery_timestamps=()
    
    # Run all batteries
    for battery in $(seq 1 $TOTAL_BATTERIES); do
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        log_battery $battery "Starting battery $battery of $TOTAL_BATTERIES"
        log_info "Estimated remaining time: $(estimate_time $battery)"
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        
        local battery_start_timestamp=$(get_timestamp)
        
        if run_battery $battery; then
            successful_batteries=$((successful_batteries + 1))
            battery_timestamps+=($battery_start_timestamp)
            log_success "Battery $battery completed successfully"
        else
            failed_batteries=$((failed_batteries + 1))
            log_error "Battery $battery failed"
            
            # Ask user if they want to continue
            echo ""
            log_warning "Battery $battery failed. Do you want to continue with remaining batteries? (y/n)"
            read -r continue_choice
            if [[ ! "$continue_choice" =~ ^[Yy]$ ]]; then
                log_info "Stopping test suite as requested"
                break
            fi
        fi
        
        # Cleanup temporary files
        cleanup_temp_files $battery_start_timestamp
        
        # Wait between batteries (except after the last one)
        if [ $battery -lt $TOTAL_BATTERIES ]; then
            log_info "Waiting 2 minutes before starting next battery..."
            sleep 120
        fi
        
        echo ""
    done
    
    # Final summary
    local overall_end_time=$(date +%s)
    local overall_duration=$((overall_end_time - overall_start_time))
    local overall_hours=$((overall_duration / 3600))
    local overall_minutes=$(((overall_duration % 3600) / 60))
    
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║                    TEST SUITE COMPLETED! 🎉                   ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""
    log_info "Total execution time: ${overall_hours}h ${overall_minutes}m"
    log_info "Successful batteries: $successful_batteries"
    log_info "Failed batteries: $failed_batteries"
    echo ""
    
    if [ ${#battery_timestamps[@]} -gt 0 ]; then
        log_info "Results directories created:"
        for timestamp in "${battery_timestamps[@]}"; do
            echo "  📁 results/${timestamp}/"
        done
        echo ""
        log_info "To analyze results across all batteries:"
        echo "  python3 run/analysis/analyze-multiple-results.py ${battery_timestamps[@]}"
    fi
    
    if [ $failed_batteries -eq 0 ]; then
        log_success "All batteries completed successfully! 🎉"
        exit 0
    else
        log_warning "Some batteries failed. Check logs for details."
        exit 1
    fi
}

# Handle interruption
trap 'echo ""; log_error "Test suite interrupted by user"; exit 130' INT

# Run main function
main "$@"
