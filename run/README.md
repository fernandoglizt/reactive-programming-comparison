# Run Scripts

Este diretório contém todos os scripts para execução e testes do projeto.

## Estrutura

```
run/
├── analysis/            # Scripts de análise de resultados (compartilhado)
│   ├── process-results.py    # Análise de resultados K6
│   └── requirements.txt      # Dependências Python
│
├── local/               # Testes locais com Docker Compose
│   ├── load-tests/
│   │   └── scenarios-local.js    # Cenários K6 para ambiente local
│   └── run-local-tests.sh        # Script principal de testes locais
│
└── gcp/                 # Deployment e testes no Google Cloud Platform
    ├── load-tests/
    │   └── scenarios.js          # Cenários K6 para GCP
    ├── build-and-push.sh         # Build e push de imagens
    ├── check-health.sh           # Verificação de saúde dos serviços
    ├── collect-metrics.sh        # Coleta de métricas do Cloud Monitoring
    ├── deploy.sh                 # Deploy no Cloud Run
    ├── run-load-tests.sh         # Execução de testes de carga
    ├── setup-gcp.sh              # Setup inicial do GCP
    ├── teardown.sh               # Limpeza de recursos
    └── README.md                 # Documentação completa do GCP
```

## Testes Locais

Para rodar testes localmente usando Docker Compose:

```bash
# Certifique-se de estar na raiz do projeto
cd /path/to/reactive-programming-comparison

# Suba os serviços
docker-compose up -d

# Execute os testes
cd run/local
./run-local-tests.sh
```

### Opções do script local:

```bash
# Todos os testes
./run-local-tests.sh

# Cenário específico
./run-local-tests.sh --scenario small

# Serviço específico
./run-local-tests.sh --service java-reactor

# Combinação
./run-local-tests.sh --scenario medium --service kotlin-flow
```

## Testes no GCP

Para rodar testes no Google Cloud Platform, consulte [`gcp/README.md`](gcp/README.md).

### Quick Start GCP:

```bash
# Certifique-se de estar na raiz do projeto
cd /path/to/reactive-programming-comparison

# Setup inicial
./run/gcp/setup-gcp.sh

# Build e push
./run/gcp/build-and-push.sh

# Deploy
./run/gcp/deploy.sh

# Testes
./run/gcp/run-load-tests.sh
```

## Análise de Resultados

Os resultados são salvos em `./results/TIMESTAMP/` e incluem:

- **JSON individuais**: Um arquivo por teste (ex: `java-reactor_small.json`)
- **REPORT.txt**: Análise comparativa completa com rankings
- **summary.csv**: Dados tabulares para análise adicional

Para processar os resultados manualmente:

```bash
python3 run/gcp/analysis/process-results.py ./results/TIMESTAMP/
```

## Diferenças Local vs GCP

| Aspecto | Local | GCP |
|---------|-------|-----|
| **Recursos** | 2 CPU / 1GB RAM | 1 CPU / 512MB RAM |
| **Thresholds** | P95 < 30s, P99 < 60s | P95 < 60s, P99 < 120s |
| **Timeout** | 120s | 300s |
| **Duração do teste** | ~2.5min | ~4.5min |
| **Finalidade** | Desenvolvimento/Debug | Performance real |

