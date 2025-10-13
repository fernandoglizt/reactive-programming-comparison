#!/bin/bash
set -e

PROJECT_ID=$(gcloud config get-value project 2>/dev/null)
REGION="us-central1"
REPO="reactive-comparison"
BASE_URL="$REGION-docker.pkg.dev/$PROJECT_ID/$REPO"

# Configurações conforme metodologia do artigo
CPU="1"
MEMORY="512Mi"
CONCURRENCY="250"
MAX_INSTANCES="10"
MIN_INSTANCES="0"  # 0 para cold start, alterar para 1 para warm start
TIMEOUT="300s"

if [ -z "$PROJECT_ID" ]; then
  echo "❌ Error: No GCP project configured."
  echo "Run: gcloud config set project YOUR_PROJECT_ID"
  exit 1
fi

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║           DEPLOYING SERVICES TO CLOUD RUN                      ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""
echo "📋 Configuration:"
echo "   Project ID: $PROJECT_ID"
echo "   Region: $REGION"
echo "   Resources: $CPU vCPU, $MEMORY RAM"
echo "   Concurrency: $CONCURRENCY requests/instance"
echo "   Max Instances: $MAX_INSTANCES"
echo "   Min Instances: $MIN_INSTANCES"
echo ""

# 1. Deploy slow-io (backend de simulação)
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📍 Deploying slow-io (backend)..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

gcloud run deploy slow-io \
  --image=$BASE_URL/slow-io:latest \
  --region=$REGION \
  --cpu=$CPU \
  --memory=$MEMORY \
  --max-instances=$MAX_INSTANCES \
  --min-instances=$MIN_INSTANCES \
  --concurrency=$CONCURRENCY \
  --timeout=$TIMEOUT \
  --allow-unauthenticated \
  --platform=managed \
  --port=8080 \
  --set-env-vars="BASE_DELAY_MS=50" \
  --no-cpu-throttling \
  --quiet

SLOW_IO_URL=$(gcloud run services describe slow-io --region=$REGION --format='value(status.url)')
echo "✅ slow-io deployed at: $SLOW_IO_URL"
echo ""

# 2. Deploy serviços REATIVOS
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║                   REACTIVE SERVICES 🔄                         ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

REACTIVE_SERVICES=("java-reactor" "kotlin-flow" "go-rxgo" "python-rxpy")

for service in "${REACTIVE_SERVICES[@]}"; do
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "🔄 Deploying: $service"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  
  gcloud run deploy $service \
    --image=$BASE_URL/$service:latest \
    --region=$REGION \
    --cpu=$CPU \
    --memory=$MEMORY \
    --max-instances=$MAX_INSTANCES \
    --min-instances=$MIN_INSTANCES \
    --concurrency=$CONCURRENCY \
    --timeout=$TIMEOUT \
    --allow-unauthenticated \
    --platform=managed \
    --port=8080 \
    --set-env-vars="SLOW_IO_BASE_URL=$SLOW_IO_URL,BATCH_CONCURRENCY=8,ITEM_CONCURRENCY=8" \
    --no-cpu-throttling \
    --quiet
  
  SERVICE_URL=$(gcloud run services describe $service --region=$REGION --format='value(status.url)')
  echo "✅ $service deployed at: $SERVICE_URL"
  echo ""
done

# 3. Deploy serviços IMPERATIVOS
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║                  IMPERATIVE SERVICES ⚙️                        ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

IMPERATIVE_SERVICES=("java-imperative" "kotlin-imperative" "go-imperative" "python-imperative")

for service in "${IMPERATIVE_SERVICES[@]}"; do
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "⚙️  Deploying: $service"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  
  gcloud run deploy $service \
    --image=$BASE_URL/$service:latest \
    --region=$REGION \
    --cpu=$CPU \
    --memory=$MEMORY \
    --max-instances=$MAX_INSTANCES \
    --min-instances=$MIN_INSTANCES \
    --concurrency=$CONCURRENCY \
    --timeout=$TIMEOUT \
    --allow-unauthenticated \
    --platform=managed \
    --port=8080 \
    --set-env-vars="SLOW_IO_BASE_URL=$SLOW_IO_URL,BATCH_CONCURRENCY=8,ITEM_CONCURRENCY=8" \
    --no-cpu-throttling \
    --quiet
  
  SERVICE_URL=$(gcloud run services describe $service --region=$REGION --format='value(status.url)')
  echo "✅ $service deployed at: $SERVICE_URL"
  echo ""
done

# 4. Listar todas as URLs
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║                    SERVICE URLs 📋                             ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

ALL_SERVICES=("slow-io" "${REACTIVE_SERVICES[@]}" "${IMPERATIVE_SERVICES[@]}")

for service in "${ALL_SERVICES[@]}"; do
  url=$(gcloud run services describe $service --region=$REGION --format='value(status.url)' 2>/dev/null || echo "N/A")
  printf "%-25s %s\n" "$service:" "$url"
done

echo ""
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║              DEPLOYMENT COMPLETED SUCCESSFULLY! 🎉             ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""
echo "📝 Next steps:"
echo "   1. Verify health checks: ./run/gcp/check-health.sh"
echo "   2. Run load tests: ./run/gcp/run-load-tests.sh"
echo "   3. Collect metrics: ./run/gcp/collect-metrics.sh"
echo ""

