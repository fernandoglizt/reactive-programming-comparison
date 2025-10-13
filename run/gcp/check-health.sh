#!/bin/bash
set -e

PROJECT_ID=$(gcloud config get-value project 2>/dev/null)
REGION="us-central1"

if [ -z "$PROJECT_ID" ]; then
  echo "❌ Error: No GCP project configured."
  exit 1
fi

ALL_SERVICES=(
  "slow-io"
  "java-reactor" "java-imperative"
  "kotlin-flow" "kotlin-imperative"
  "go-rxgo" "go-imperative"
  "python-rxpy" "python-imperative"
)

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║              CHECKING SERVICE HEALTH                           ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

HEALTHY=0
UNHEALTHY=0

for service in "${ALL_SERVICES[@]}"; do
  # Get service URL
  SERVICE_URL=$(gcloud run services describe $service \
    --region=$REGION \
    --format='value(status.url)' 2>/dev/null)
  
  if [ -z "$SERVICE_URL" ]; then
    printf "%-25s ⚠️  NOT DEPLOYED\n" "$service:"
    UNHEALTHY=$((UNHEALTHY + 1))
    continue
  fi
  
  # Check /ping endpoint (healthz is reserved by Cloud Run)
  HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" "$SERVICE_URL/ping" 2>/dev/null || echo "000")
  
  if [ "$HTTP_CODE" = "200" ]; then
    printf "%-25s ✅ HEALTHY (200)\n" "$service:"
    HEALTHY=$((HEALTHY + 1))
  else
    printf "%-25s ❌ UNHEALTHY ($HTTP_CODE)\n" "$service:"
    UNHEALTHY=$((UNHEALTHY + 1))
  fi
done

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Summary: $HEALTHY healthy, $UNHEALTHY unhealthy/not deployed"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ $UNHEALTHY -gt 0 ]; then
  exit 1
fi

