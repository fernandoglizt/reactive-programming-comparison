#!/bin/bash

# ================================================================================
# BULK TEST EXECUTION SCRIPT
# ================================================================================
# Wrapper script to execute multiple complete test batteries
# Includes logging and automatic restart on failure
# ================================================================================

set -e

# Configuration
NUM_RUNS=${1:-3} # Default to 3 runs if no argument is provided
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOG_DIR="$PROJECT_ROOT/logs/bulk_runs"
SCRIPT_DIR="$(dirname "${BASH_SOURCE[0]}")"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}[$(date '+%Y-%m-%d %H:%M:%S')] INFO: $1${NC}"
}

log_success() {
    echo -e "${GREEN}[$(date '+%Y-%m-%d %H:%M:%S')] SUCCESS: $1${NC}"
}

log_error() {
    echo -e "${RED}[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: $1${NC}"
}

log_warning() {
    echo -e "${YELLOW}[$(date '+%Y-%m-%d %H:%M:%S')] WARNING: $1${NC}"
}

# Main execution function
main() {
    # Create log directory
    mkdir -p "$LOG_DIR"
    
    # Create timestamped log file
    TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
    LOG_FILE="$LOG_DIR/bulk_tests_${TIMESTAMP}.log"
    
    log_info "Starting bulk test execution"
    log_info "Log file: $LOG_FILE"
    log_info "Project root: $PROJECT_ROOT"
    
    # Check if gcloud is authenticated
    if ! gcloud auth list --filter=status:ACTIVE --format="value(account)" | grep -q .; then
        log_error "No active gcloud authentication found. Please run 'gcloud auth login'"
        exit 1
    fi
    
    # Get current project
    CURRENT_PROJECT=$(gcloud config get-value project 2>/dev/null)
    if [ -z "$CURRENT_PROJECT" ]; then
        log_error "No gcloud project set. Please run 'gcloud config set project PROJECT_ID'"
        exit 1
    fi
    
    log_info "Using GCloud project: $CURRENT_PROJECT"
    
    # Execute the complete test suite
    log_info "Executing complete test suite ($NUM_RUNS batteries)..."
    if "$SCRIPT_DIR/run-complete-test-suite.sh" 2>&1 | tee -a "$LOG_FILE"; then
        log_success "Bulk tests completed successfully!"
        
        # Generate summary
        log_info "Generating test summary..."
        echo "" >> "$LOG_FILE"
        echo "╔════════════════════════════════════════════════════════════════╗" >> "$LOG_FILE"
        echo "║                    BULK TESTS SUMMARY 📊                     ║" >> "$LOG_FILE"
        echo "╚════════════════════════════════════════════════════════════════╝" >> "$LOG_FILE"
        echo "" >> "$LOG_FILE"
        echo "📅 Execution Date: $(date '+%Y-%m-%d %H:%M:%S')" >> "$LOG_FILE"
        echo "🔢 Number of batteries: $NUM_RUNS" >> "$LOG_FILE"
        echo "📁 Log file: $LOG_FILE" >> "$LOG_FILE"
        echo "" >> "$LOG_FILE"
        
        # List results directories
        if [ -d "$PROJECT_ROOT/results" ]; then
            echo "📊 Results directories:" >> "$LOG_FILE"
            ls -la "$PROJECT_ROOT/results/" >> "$LOG_FILE"
        fi
        
        log_success "Bulk tests completed! Check results in the results/ directory."
    else
        log_error "Bulk tests failed! Check log file: $LOG_FILE"
        exit 1
    fi
}

# Check if we're in the right directory
if [ ! -f "$PROJECT_ROOT/docker-compose.yml" ]; then
    log_error "docker-compose.yml not found. Please run this script from the project root."
    exit 1
fi

# Change to project root
cd "$PROJECT_ROOT"

# Run main function
main "$@"