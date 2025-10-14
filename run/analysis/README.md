# Scripts de Análise

Este diretório contém scripts para processar e analisar os resultados dos testes de carga. Os scripts são compartilhados entre testes locais e testes no GCP.

## Arquivos

### `process-results.py`

Script Python que processa os resultados JSON gerados pelo K6 e produz análises comparativas.

**Funcionalidades:**
- Carrega todos os arquivos JSON de um diretório de resultados
- Extrai métricas de latência, throughput e taxa de erro
- Gera 4 tipos de comparações:
  1. **Intra-linguagem**: Reativo vs Imperativo por linguagem
  2. **Inter-reativo**: Ranking entre frameworks reativos
  3. **Inter-imperativo**: Ranking entre implementações imperativas
  4. **Geral**: Ranking completo de todos os serviços
- Exporta resultados em CSV e TXT

**Uso:**
```bash
# Instalar dependências
pip install -r requirements.txt

# Processar resultados
python3 process-results.py /caminho/para/results/TIMESTAMP/
```

**Saídas geradas:**
- `summary.csv` - Dados tabulares com todas as métricas
- `REPORT.txt` - Análise comparativa formatada em texto

### `analyze-gcp-metrics.py`

Script Python que analisa métricas coletadas do Cloud Monitoring e gera relatórios comparativos.

**Funcionalidades:**
- Carrega métricas JSON coletadas via API REST do Cloud Monitoring
- Analisa CPU, memória, latência e contagem de requisições
- Gera rankings por tipo de métrica
- Salva resultados automaticamente no diretório de resultados correspondente
- Exporta análise em JSON e relatório formatado em texto

**Uso:**
```bash
# Analisar métricas coletadas
python3 analyze-gcp-metrics.py ./metrics/TIMESTAMP/
```

**Saídas geradas:**
- `metrics_analysis.json` - Dados estruturados das métricas analisadas
- `METRICS_REPORT.txt` - Relatório formatado com rankings e estatísticas

### `analyze-multiple-results.py`

Script Python que analisa múltiplos conjuntos de resultados para gerar análises estatísticas e médias.

**Funcionalidades:**
- Carrega múltiplos diretórios de resultados de testes
- Calcula médias, desvios padrão e estatísticas de throughput, latência e taxa de erro
- Gera comparações estatísticas entre diferentes execuções
- Identifica outliers e variações de performance
- Exporta análise consolidada com dados estatísticos

**Uso:**
```bash
# Analisar múltiplos resultados específicos
python3 analyze-multiple-results.py \
  ./results/20251013_123456 \
  ./results/20251013_234567 \
  ./results/20251013_345678

# Ou analisar todos os diretórios timestamped em uma pasta
python3 analyze-multiple-results.py ./results/
```

**Saídas geradas:**
- `multiple_analysis_TIMESTAMP/` - Diretório com análise consolidada
  - `averaged_summary.csv` - Médias e estatísticas de todas as execuções
  - `MULTIPLE_RESULTS_REPORT.txt` - Relatório comparativo detalhado
  - `analysis_data.json` - Dados estruturados para análise posterior

### `requirements.txt`

Dependências Python necessárias para executar os scripts de análise:
- `pandas` - Manipulação e análise de dados
- `numpy` - Operações numéricas
- `json` - Processamento de arquivos JSON (built-in)

## Estrutura dos Dados de Entrada

O script espera arquivos JSON no formato K6 (uma linha por evento) contendo:

```json
{
  "type": "Point",
  "metric": "processing_duration",
  "data": {
    "time": "2025-10-13T00:00:00Z",
    "value": 150.5,
    "tags": {...}
  }
}
```

**Métricas esperadas:**
- `http_req_duration` - Latência total da requisição HTTP
- `processing_duration` - Tempo de processamento interno
- `throughput` - Eventos processados por segundo
- `errors` - Taxa de erro (boolean)

## Estrutura dos Dados de Saída

### summary.csv

Formato tabular com uma linha por teste (service × scenario):

```csv
service,scenario,latency_p50,latency_p95,latency_p99,proc_duration_p50,throughput_mean,error_rate,paradigm,language
java-reactor,small,157.5,163.5,180.6,155.0,642.0,0.0,reactive,java
```

### REPORT.txt

Relatório formatado em texto com:
- Cabeçalho e estatísticas gerais
- Comparações intra-linguagem com percentuais de melhoria
- Rankings por cenário com emojis (🥇🥈🥉)
- Sumário estatístico agregado

## Uso com Testes Locais

```bash
cd run/local
./run-local-tests.sh --scenario small

# Resultados automaticamente processados em:
# ../../results/local_TIMESTAMP/
```

## Uso com Testes GCP

### Execução Única
```bash
./run/gcp/run-load-tests.sh

# Resultados automaticamente processados em:
# ./results/TIMESTAMP/

# Coletar e analisar métricas do Cloud Monitoring:
./run/gcp/collect-metrics.sh "START_TIME" "END_TIME"
python3 ./run/analysis/analyze-gcp-metrics.py ./metrics/TIMESTAMP/
```

### Execução em Lote (Bulk Testing)
```bash
# Executar múltiplas baterias
./run/gcp/run-bulk-tests.sh 3

# Analisar todos os resultados gerados
python3 ./run/analysis/analyze-multiple-results.py \
  ./results/20251013_123456 \
  ./results/20251013_234567 \
  ./results/20251013_345678

# Resultados consolidados salvos em:
# ./results/multiple_analysis_TIMESTAMP/
```

### Resultados das Métricas
- `./results/TIMESTAMP/metrics_analysis.json`
- `./results/TIMESTAMP/METRICS_REPORT.txt`

## Processamento Manual

Se necessário processar resultados manualmente:

```bash
# Processar resultados K6
python3 run/analysis/process-results.py ./results/TIMESTAMP/

# Analisar métricas Cloud Monitoring
python3 run/analysis/analyze-gcp-metrics.py ./metrics/TIMESTAMP/
```

## Extensão

Para adicionar novas métricas ou tipos de análise, edite `process-results.py`:

1. **Adicionar nova métrica**: Atualize a função que extrai métricas do JSON
2. **Novo tipo de comparação**: Adicione uma seção na geração do REPORT.txt
3. **Novos formatos de saída**: Adicione funções para exportar em outros formatos (Parquet, Excel, etc.)

