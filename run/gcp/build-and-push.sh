#!/bin/bash
set -e

PROJECT_ID=$(gcloud config get-value project 2>/dev/null)
REGION="us-central1"
REPO="reactive-comparison"
BASE_URL="$REGION-docker.pkg.dev/$PROJECT_ID/$REPO"
GIT_SHA=$(git rev-parse --short HEAD 2>/dev/null || echo "latest")

if [ -z "$PROJECT_ID" ]; then
  echo "❌ Error: No GCP project configured."
  echo "Run: gcloud config set project YOUR_PROJECT_ID"
  exit 1
fi

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║         BUILDING AND PUSHING IMAGES TO ARTIFACT REGISTRY      ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""
echo "📋 Configuration:"
echo "   Project ID: $PROJECT_ID"
echo "   Region: $REGION"
echo "   Repository: $REPO"
echo "   Git SHA: $GIT_SHA"
echo ""

# Array associativo: service_name => path
declare -A SERVICES=(
  ["java-reactor"]="app/reactive/java-reactor"
  ["java-imperative"]="app/imperative/java-imperative"
  ["kotlin-flow"]="app/reactive/kotlin-flow"
  ["kotlin-imperative"]="app/imperative/kotlin-imperative"
  ["go-rxgo"]="app/reactive/go-rxgo"
  ["go-imperative"]="app/imperative/go-imperative"
  ["python-rxpy"]="app/reactive/python-rxpy"
  ["python-imperative"]="app/imperative/python-imperative"
  ["slow-io"]="app/slow-io"
)

# Contador
TOTAL=${#SERVICES[@]}
CURRENT=0

for service in "${!SERVICES[@]}"; do
  CURRENT=$((CURRENT + 1))
  path="${SERVICES[$service]}"
  
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "[$CURRENT/$TOTAL] 🏗️  Building: $service"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  
  if [ ! -d "$path" ]; then
    echo "⚠️  Warning: Directory $path not found, skipping..."
    continue
  fi
  
  echo "   📂 Path: $path"
  echo "   🏷️  Tags: latest, $GIT_SHA"
  echo ""
  
  # Build
  docker build -t $BASE_URL/$service:latest \
    -t $BASE_URL/$service:$GIT_SHA \
    ./$path
  
  if [ $? -ne 0 ]; then
    echo "❌ Build failed for $service"
    exit 1
  fi
  
  echo ""
  echo "   📤 Pushing to Artifact Registry..."
  
  # Push
  docker push $BASE_URL/$service:latest
  docker push $BASE_URL/$service:$GIT_SHA
  
  if [ $? -ne 0 ]; then
    echo "❌ Push failed for $service"
    exit 1
  fi
  
  echo "   ✅ $service completed"
  echo ""
done

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║            ALL IMAGES BUILT AND PUSHED SUCCESSFULLY! 🎉        ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""
echo "Next step: Deploy to Cloud Run"
echo "Run: ./run/gcp/deploy.sh"






