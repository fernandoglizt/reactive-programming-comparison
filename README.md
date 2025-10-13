# Programação Reativa: Um Estudo Comparativo de Ferramentas e Linguagens

Este repositório contém o código-fonte e os scripts utilizados no artigo **"Programação Reativa: Um Estudo Comparativo de Ferramentas e Linguagens"**, que realiza uma análise comparativa de ferramentas de programação reativa em diferentes linguagens, avaliando desempenho, uso de recursos e complexidade de desenvolvimento.

## 🔬 Tecnologias Analisadas

### Implementações Reativas
- **Java**: Project Reactor (Spring WebFlux)
- **Kotlin**: Coroutines + Flow (Spring WebFlux)
- **Go**: RxGo
- **Python**: RxPY

### Implementações Imperativas (baseline de comparação)
- **Java**: Virtual Threads (Spring Boot)
- **Kotlin**: Coroutines (Spring Boot)
- **Go**: Goroutines
- **Python**: asyncio

Cada implementação consiste em um microserviço equivalente que processa eventos em lote, realiza chamadas HTTP assíncronas a um serviço downstream e retorna métricas de desempenho.

## 🏗️ Estrutura do Repositório

```
reactive-programming-comparison/
├── app/                          # Código-fonte das aplicações
│   ├── reactive/                 # Implementações reativas
│   ├── imperative/              # Implementações imperativas
│   └── slow-io/                 # Simulador de I/O (serviço downstream)
│
├── run/                         # Scripts de execução e testes
│   ├── local/                   # Testes locais com Docker Compose
│   └── gcp/                     # Deployment e testes no Cloud Run
│
├── results/                     # Resultados dos testes de carga
│   └── TIMESTAMP/
│       ├── *.json               # Resultados individuais (K6)
│       ├── REPORT.txt           # Análise comparativa completa
│       └── summary.csv          # Dados tabulares
│
└── docker-compose.yml           # Orquestração local dos serviços
```

## 🚀 Reproduzindo os Experimentos

### Pré-requisitos

- **Docker** e **Docker Compose**
- **K6** - Ferramenta de testes de carga ([instalação](https://k6.io/docs/getting-started/installation/))
- **Python 3.11+** - Para análise de resultados (opcional)
- **Google Cloud SDK** - Para testes no GCP (opcional)

### Testes Locais

#### 1. Subir os Serviços

```bash
# Iniciar todos os serviços (8 implementações + slow-io)
docker-compose up -d

# Verificar status
docker-compose ps
```

#### 2. Executar Testes de Carga

```bash
# Executar todos os testes (8 serviços × 5 cenários)
cd run/local
./run-local-tests.sh

# Ou executar testes específicos
./run-local-tests.sh --scenario small
./run-local-tests.sh --service java-reactor
./run-local-tests.sh --scenario medium --service kotlin-flow
```

Os resultados serão salvos em `./results/local_TIMESTAMP/` com análise comparativa automática.

#### 3. Analisar Resultados

```bash
# Processar resultados manualmente (opcional)
pip install -r run/analysis/requirements.txt
python3 run/analysis/process-results.py ./results/local_TIMESTAMP/
```

### Testes no Cloud Run (GCP)

Para executar os testes no Google Cloud Platform, replicando o ambiente de produção usado no artigo:

```bash
# Setup inicial (configurar projeto, APIs, registry)
./run/gcp/setup-gcp.sh

# Build e push das imagens
./run/gcp/build-and-push.sh

# Deploy dos serviços
./run/gcp/deploy.sh

# Executar testes de carga
./run/gcp/run-load-tests.sh
```

Consulte [`run/gcp/README.md`](run/gcp/README.md) para documentação completa.

## 📊 Cenários de Teste

Os experimentos utilizam 5 cenários de carga progressiva:

| Cenário | Eventos | Batch Size | Delay (ms) | Descrição |
|---------|---------|------------|------------|-----------|
| small   | 100     | 10         | 50         | Carga baixa |
| medium  | 250     | 25         | 50         | Carga média |
| large   | 500     | 50         | 30         | Carga alta |
| xlarge  | 1000    | 100        | 20         | Carga muito alta |
| xxlarge | 2000    | 200        | 10         | Carga extrema |

Cada cenário é executado com rampa de carga gradual (warm-up, sustentação, pico, cool-down) para avaliar o comportamento das implementações sob diferentes níveis de concorrência.

## 📈 Interpretando os Resultados

Após executar os testes, três tipos de saída estarão disponíveis:

### 1. Arquivos JSON Individuais
Cada teste gera um arquivo `{service}_{scenario}.json` com dados brutos do K6, incluindo:
- Métricas HTTP (latências p50/p95/p99, throughput, taxa de erro)
- Métricas customizadas (duração de processamento, eventos/segundo)

### 2. Relatório Comparativo (`REPORT.txt`)
Análise automática consolidada contendo:
- **Comparação Intra-linguagem**: Reativo vs Imperativo para cada linguagem
- **Comparação Inter-frameworks**: Ranking entre todas as implementações reativas
- **Comparação Inter-imperativas**: Ranking entre todas as implementações imperativas
- **Ranking Geral**: Classificação completa de todas as 8 implementações

### 3. Dados Tabulares (`summary.csv`)
Planilha com todas as métricas agregadas por serviço e cenário, útil para:
- Análise estatística adicional
- Geração de gráficos customizados
- Importação em ferramentas de visualização

### Métricas Principais

- **Latência (p50/p95/p99)**: Tempo de resposta das requisições HTTP
- **Processing Duration**: Tempo interno de processamento de eventos
- **Throughput**: Eventos processados por segundo
- **Error Rate**: Taxa de falhas (timeouts, erros HTTP)
- **Uso de CPU/Memória**: Disponível via Cloud Monitoring (GCP) ou Docker stats (local)

## ⚙️ Configuração dos Serviços

Todas as implementações expõem os mesmos parâmetros via variáveis de ambiente:

| Variável | Descrição | Padrão |
|----------|-----------|--------|
| `PORT` | Porta do serviço | Específico por serviço |
| `MAX_COUNT` | Limite máximo de eventos por requisição | 200000 |
| `BATCH_CONCURRENCY` | Lotes processados em paralelo | 4 |
| `ITEM_CONCURRENCY` | Chamadas HTTP simultâneas por lote | 64 |
| `DOWNSTREAM_TIMEOUT_MS` | Timeout para chamadas externas | 2000 |
| `RETRY_ATTEMPTS` | Tentativas em caso de falha | 1 |
| `LOG_LEVEL` | Nível de log | INFO |

**Payload de exemplo** para `POST /process`:
```json
{
  "count": 1000,
  "batch": 100,
  "io_delay_ms": 50,
  "downstream_url": "http://slow-io:8080/slow"
}
```

## 🔬 Metodologia de Comparação

Para garantir um comparativo justo, todas as implementações seguem os mesmos princípios:

1. **Pipeline equivalente**: range → map → filter → batch → HTTP calls → reduce
2. **Mesma lógica de negócio**: Processamento de eventos em lote com chamadas assíncronas
3. **Configuração padronizada**: Mesmos limites de recursos (1 vCPU, 512 MB no GCP)
4. **Mesmos cenários de teste**: Cargas idênticas aplicadas a todos os serviços
5. **Ambiente controlado**: Cloud Run fully managed para isolar variações de infraestrutura

## 📖 Documentação Adicional

- [`run/local/`](run/local/) - Scripts e cenários para testes locais
- [`run/gcp/README.md`](run/gcp/README.md) - Guia completo de deployment no GCP
- [`run/README.md`](run/README.md) - Visão geral dos scripts de execução

## 🔗 Referências

Este código implementa os experimentos descritos no artigo científico publicado. Os resultados completos, análise detalhada e discussão estão disponíveis no artigo.
