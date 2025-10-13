#!/bin/bash
set -e

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║              GCP PROJECT SETUP                                 ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

# Check if gcloud is installed
if ! command -v gcloud &> /dev/null; then
  echo "❌ Error: gcloud CLI is not installed."
  echo "Install it from: https://cloud.google.com/sdk/docs/install"
  exit 1
fi

# Check if logged in
if ! gcloud auth list --filter=status:ACTIVE --format="value(account)" &> /dev/null; then
  echo "🔐 Authenticating with Google Cloud..."
  gcloud auth login
fi

# Get or set project
PROJECT_ID=$(gcloud config get-value project 2>/dev/null)

if [ -z "$PROJECT_ID" ]; then
  echo ""
  echo "No project configured. Please enter your GCP Project ID:"
  read -p "Project ID: " PROJECT_ID
  
  if [ -z "$PROJECT_ID" ]; then
    echo "❌ Error: Project ID cannot be empty."
    exit 1
  fi
  
  gcloud config set project $PROJECT_ID
fi

echo ""
echo "📋 Configuration:"
echo "   Project ID: $PROJECT_ID"
echo "   Region: us-central1"
echo ""

# Enable required APIs
echo "🔧 Enabling required APIs..."
echo ""

APIS=(
  "run.googleapis.com"
  "artifactregistry.googleapis.com"
  "monitoring.googleapis.com"
  "logging.googleapis.com"
  "cloudbuild.googleapis.com"
)

for api in "${APIS[@]}"; do
  echo "  → Enabling $api..."
  gcloud services enable $api --project=$PROJECT_ID 2>/dev/null || echo "    (already enabled)"
done

echo ""
echo "📦 Creating Artifact Registry repository..."
echo ""

gcloud artifacts repositories create reactive-comparison \
  --repository-format=docker \
  --location=us-central1 \
  --description="Reactive vs Imperative microservices comparison" \
  --project=$PROJECT_ID 2>/dev/null || echo "  (repository already exists)"

echo ""
echo "🔐 Configuring Docker authentication..."
echo ""

gcloud auth configure-docker us-central1-docker.pkg.dev --quiet

echo ""
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║              SETUP COMPLETED SUCCESSFULLY! ✅                  ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""
echo "📝 Next steps:"
echo "   1. Build and push images: ./run/gcp/build-and-push.sh"
echo "   2. Deploy to Cloud Run: ./run/gcp/deploy.sh"
echo "   3. Check health: ./run/gcp/check-health.sh"
echo "   4. Run load tests: ./run/gcp/run-load-tests.sh"
echo ""






