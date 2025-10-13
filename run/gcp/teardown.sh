#!/bin/bash

PROJECT_ID=$(gcloud config get-value project 2>/dev/null)
REGION="us-central1"
REPO="reactive-comparison"

if [ -z "$PROJECT_ID" ]; then
  echo "❌ Error: No GCP project configured."
  exit 1
fi

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║              TEARDOWN GCP RESOURCES                            ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""
echo "⚠️  WARNING: This will delete all Cloud Run services and Artifact Registry images."
echo ""
read -p "Are you sure you want to continue? (yes/no): " CONFIRM

if [ "$CONFIRM" != "yes" ]; then
  echo "Aborted."
  exit 0
fi

ALL_SERVICES=(
  "slow-io"
  "java-reactor" "java-imperative"
  "kotlin-flow" "kotlin-imperative"
  "go-rxgo" "go-imperative"
  "python-rxpy" "python-imperative"
)

echo ""
echo "🗑️  Deleting Cloud Run services..."
echo ""

for service in "${ALL_SERVICES[@]}"; do
  echo "  → Deleting $service..."
  gcloud run services delete $service \
    --region=$REGION \
    --quiet 2>/dev/null || echo "    (not found)"
done

echo ""
echo "🗑️  Deleting Artifact Registry repository..."
echo ""

gcloud artifacts repositories delete $REPO \
  --location=$REGION \
  --quiet 2>/dev/null || echo "  (not found)"

echo ""
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║              TEARDOWN COMPLETED ✅                             ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""






