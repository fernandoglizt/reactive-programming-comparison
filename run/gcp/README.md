# Deployment e Testes no GCP

Este diretório contém scripts para fazer deployment e testar a comparação de programação reativa no Google Cloud Platform (GCP) usando Cloud Run.

## Pré-requisitos

### Ambiente Local
- **Google Cloud SDK** (gcloud CLI) - [Guia de instalação](https://cloud.google.com/sdk/docs/install)
- **K6** - Ferramenta de testes de carga - [Guia de instalação](https://k6.io/docs/getting-started/installation/)
- **Docker** - Para construir imagens
- **Python 3.11+** - Para scripts de análise

### Requisitos no GCP
- Projeto GCP ativo com faturamento habilitado
- Quota suficiente para instâncias do Cloud Run (recomendado: 10 instâncias por serviço)
- APIs habilitadas: Cloud Run, Artifact Registry, Cloud Monitoring, Cloud Logging

## Início Rápido

### 1. Configuração Inicial

```bash
# Autenticar com o GCP
gcloud auth login

# Configurar Docker para Artifact Registry
gcloud auth configure-docker us-central1-docker.pkg.dev

# Executar script de setup (habilita APIs, cria registry)
./run/gcp/setup-gcp.sh
```

### 2. Build e Deploy

```bash
# Construir todas as imagens Docker e enviar para Artifact Registry
./run/gcp/build-and-push.sh

# Fazer deploy de todos os serviços no Cloud Run
./run/gcp/deploy.sh

# Verificar se todos os serviços estão saudáveis
./run/gcp/check-health.sh
```

### 3. Executar Testes de Carga

Instalar K6 (se ainda não estiver instalado):

```bash
# Manjaro/Arch
sudo pacman -S k6

# Ubuntu/Debian
sudo gpg -k
sudo gpg --no-default-keyring --keyring /usr/share/keyrings/k6-archive-keyring.gpg --keyserver hkp://keyserver.ubuntu.com:80 --recv-keys C5AD17C747E3415A3642D57D77C6C491D6AC1D69
echo "deb [signed-by=/usr/share/keyrings/k6-archive-keyring.gpg] https://dl.k6.io/deb stable main" | sudo tee /etc/apt/sources.list.d/k6.list
sudo apt-get update
sudo apt-get install k6

# macOS
brew install k6
```

#### Executar Testes Únicos

```bash
# Executar suite completa de testes (todos os serviços, todos os cenários)
./run/gcp/run-load-tests.sh
```

#### Executar Testes em Lote (Bulk Testing)

Para obter resultados mais confiáveis através de múltiplas execuções:

```bash
# Executar 3 baterias completas (padrão)
./run/gcp/run-bulk-tests.sh

# Executar número específico de baterias
./run/gcp/run-bulk-tests.sh 5
```

Isso irá:
- Testar 8 serviços (4 reativos + 4 imperativos)
- Executar 5 cenários (small, medium, large, xlarge, xxlarge)
- **Bulk testing**: Executar múltiplas baterias sequencialmente
- Gerar logs detalhados para cada execução
- Salvar resultados em diretórios separados por timestamp
- Salvar resultados em `./results/TIMESTAMP/`
- Gerar análise comparativa

### 4. Coletar Métricas do Cloud Monitoring

```bash
# Obter horários de início e fim da sua execução de teste
START_TIME="2025-01-10T10:00:00Z"  # Ajustar para o horário de início do teste
END_TIME="2025-01-10T18:00:00Z"    # Ajustar para o horário de fim do teste

# Coletar métricas (CPU, Memória, Latência, Contagem de Requisições)
./run/gcp/collect-metrics.sh "$START_TIME" "$END_TIME"

# Analisar métricas coletadas (salva automaticamente no diretório de resultados correspondente)
python3 ./run/analysis/analyze-gcp-metrics.py ./metrics/TIMESTAMP/
```

### 5. Analisar Resultados

```bash
# Instalar dependências Python
pip install -r run/analysis/requirements.txt

# Processar resultados do K6 (execução única)
python3 run/analysis/process-results.py ./results/TIMESTAMP/

# Analisar múltiplos resultados (após bulk testing)
python3 run/analysis/analyze-multiple-results.py \
  ./results/20251013_123456 \
  ./results/20251013_234567 \
  ./results/20251013_345678
```

## Configuração

### Limites de Recursos (por serviço)

Conforme especificado na metodologia de pesquisa:
- **CPU**: 1 vCPU
- **Memória**: 512 MB
- **Concorrência**: 250 requisições/instância
- **Instâncias Máximas**: 10
- **Timeout**: 300 segundos

Estes parâmetros são configurados em `run/gcp/deploy.sh`.

### Cenários de Teste

Definidos em `run/gcp/load-tests/scenarios.js`:

| Cenário | Eventos | Batch Size | Delay (ms) | Descrição |
|---------|---------|------------|------------|-----------|
| small   | 100     | 10         | 50         | Volume baixo |
| medium  | 250     | 25         | 50         | Volume médio |
| large   | 500     | 50         | 30         | Volume alto |
| xlarge  | 1000    | 100        | 20         | Volume muito alto |
| xxlarge | 2000    | 200        | 10         | Volume extremo |

### Thresholds de Teste

Thresholds do K6 definidos em scenarios.js:
- **Duração da Requisição HTTP**: P95 < 60s, P99 < 120s
- **Taxa de Falha de Requisição HTTP**: < 15%
- **Taxa de Erro**: < 15%

## Referência dos Scripts

### Setup e Deployment

- **`setup-gcp.sh`** - Configuração inicial do projeto GCP (habilitar APIs, criar registry)
- **`build-and-push.sh`** - Construir todas as imagens Docker e enviar para Artifact Registry
- **`deploy.sh`** - Fazer deploy de todos os serviços no Cloud Run
- **`check-health.sh`** - Verificar se todos os serviços estão saudáveis

### Testes

- **`run-load-tests.sh`** - Executar suite completa de testes de carga com K6
- **`collect-metrics.sh`** - Coletar métricas do Cloud Monitoring

### Análise

- **`../analysis/process-results.py`** - Processar resultados do K6 e gerar relatórios (compartilhado com testes locais)
- **`../analysis/analyze-gcp-metrics.py`** - Analisar métricas do Cloud Monitoring coletadas via API REST

### Limpeza

- **`teardown.sh`** - Deletar todos os serviços do Cloud Run e imagens do Artifact Registry

## Tipos de Comparação

A análise gera quatro tipos de comparações:

### 1. Intra-Linguagem (Reativo vs Imperativo por linguagem)
- Java: Reactor vs Virtual Threads
- Kotlin: Flow vs Coroutines
- Go: RxGo vs Goroutines
- Python: RxPY vs asyncio

### 2. Inter-Reativo (Frameworks reativos)
- Java Reactor vs Kotlin Flow vs Go RxGo vs Python RxPY

### 3. Inter-Imperativo (Implementações imperativas)
- Java VThreads vs Kotlin Coroutines vs Go Goroutines vs Python asyncio

### 4. Geral (Todos os 8 serviços)
- Ranking completo e comparação

## Métricas Coletadas

### Métricas do K6
- Duração da requisição HTTP (p50, p95, p99)
- Duração do processamento (nível de aplicação)
- Throughput (eventos/seg, requisições/seg)
- Taxa de erro

### Métricas do Cloud Monitoring
- Utilização de CPU (%)
- Utilização de memória (%)
- Latências de requisição (p50, p95, p99)
- Contagem de requisições
- Contagem de instâncias

**Coleta via API REST:** O script `collect-metrics.sh` utiliza a API REST do Cloud Monitoring diretamente para coletar métricas, garantindo compatibilidade e funcionalidade.

## Custos

Custos estimados para suite completa de testes (depende do uso):
- **Cloud Run**: ~$10-20 USD (pay-per-use, inclui CPU/memória/requisições)
- **Artifact Registry**: ~$0.10/GB armazenamento
- **Cloud Monitoring**: Tier gratuito geralmente suficiente
- **Egress**: Mínimo (serviços na mesma região)

**Total**: ~$10-25 USD para execução completa dos testes

## Solução de Problemas

### Problemas de Autenticação

```bash
# Re-autenticar
gcloud auth login
gcloud auth application-default login

# Re-configurar Docker
gcloud auth configure-docker us-central1-docker.pkg.dev
```

### Falhas no Deploy de Serviços

```bash
# Verificar logs
gcloud run services logs read SERVICE_NAME --region=us-central1

# Descrever serviço
gcloud run services describe SERVICE_NAME --region=us-central1
```

### Falhas nos Testes K6

Verifique os arquivos JSON de saída em `./results/TIMESTAMP/` para informações detalhadas sobre erros.

### Quota Insuficiente

Se atingir limites de quota:
1. Vá para GCP Console → IAM & Admin → Quotas
2. Solicite aumento para CPU/Memória/Instâncias do Cloud Run

## Scripts Disponíveis

### Scripts de Deployment
- **`setup-gcp.sh`** - Configuração inicial do GCP (APIs, Artifact Registry)
- **`build-and-push.sh`** - Build e push de todas as imagens Docker
- **`deploy.sh`** - Deploy de todos os serviços no Cloud Run
- **`check-health.sh`** - Verificação de saúde de todos os serviços

### Scripts de Testes
- **`run-load-tests.sh`** - Execução de uma bateria completa de testes K6
- **`run-bulk-tests.sh`** - Execução de múltiplas baterias para análise estatística
- **`run-complete-test-suite.sh`** - Suite completa (testes + métricas + análise)

### Scripts de Análise
- **`collect-metrics.sh`** - Coleta métricas do Cloud Monitoring
- **`../analysis/process-results.py`** - Processamento de resultados K6
- **`../analysis/analyze-gcp-metrics.py`** - Análise de métricas do Cloud Monitoring
- **`../analysis/analyze-multiple-results.py`** - Análise estatística de múltiplos resultados

## Boas Práticas

1. **Warm-up**: Sempre faça warm-up dos serviços antes dos testes formais (o script faz isso automaticamente)
2. **Cooldown**: Aguarde entre testes para evitar interferência (o script inclui 30s de cooldown)
3. **Execuções Múltiplas**: Execute os testes múltiplas vezes (3-5) para validade estatística usando `run-bulk-tests.sh`
4. **Timing Consistente**: Execute todos os testes na mesma janela de tempo para minimizar variabilidade externa
5. **Monitorar Custos**: Verifique o faturamento do GCP regularmente durante os testes

## Referências

- [Documentação do Cloud Run](https://cloud.google.com/run/docs)
- [Documentação do K6](https://k6.io/docs/)
- [Documentação do Artifact Registry](https://cloud.google.com/artifact-registry/docs)
- [Documentação do Cloud Monitoring](https://cloud.google.com/monitoring/docs)
