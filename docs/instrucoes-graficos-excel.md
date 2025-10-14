# Instruções para Criar Gráficos no Excel

## Figura 1: Arquitetura dos Microserviços

### Opção 1: Usar o Diagrama Mermaid
1. Acesse https://mermaid.live/
2. Cole o código do diagrama do arquivo `figura1-arquitetura-simples.md`
3. Exporte como PNG/SVG
4. Insira no artigo

### Opção 2: Criar no Excel/Word
1. Use a ferramenta SmartArt do Word/Excel
2. Crie um diagrama de fluxo simples com as seguintes caixas:
   - **K6 Load Tester** (vermelho claro)
   - **Java Reactor** (azul claro)
   - **Kotlin Flow** (azul claro)
   - **Go RxGo** (azul claro)
   - **Python RxPY** (azul claro)
   - **Java Imperative** (rosa claro)
   - **Kotlin Imperative** (rosa claro)
   - **Go Imperative** (rosa claro)
   - **Python Imperative** (rosa claro)
   - **Slow-IO Service** (laranja claro)

## Figura 2: Comparação de Throughput

### Dados para o Gráfico:
```
Serviço                    Throughput (ev/s)
Java Reactor              534.34
Kotlin Flow               525.86
Go Imperative             38.93
Java Imperative           107.85
Kotlin Imperative         127.78
Python Imperative         42.76
Go RxGo                   36.55
Python RxPY               30.83
```

### Instruções Excel:
1. Crie uma tabela com os dados acima
2. Selecione os dados
3. Insira > Gráfico de Barras
4. Configure:
   - Título: "Comparação de Throughput entre Implementações"
   - Eixo X: "Serviços"
   - Eixo Y: "Throughput (eventos/segundo)"
5. Use cores diferentes para reativo (azul) vs imperativo (vermelho)

## Figura 3: Comparação de Latência P95

### Dados para o Gráfico:
```
Serviço                    Latência P95 (ms)
Kotlin Flow               6.480
Java Reactor              6.069
Go Imperative             25.782
Java Imperative           37.719
Kotlin Imperative         32.595
Python Imperative         64.507
Go RxGo                   40.637
Python RxPY               78.871
```

### Instruções Excel:
1. Crie uma tabela com os dados acima
2. Selecione os dados
3. Insira > Gráfico de Barras (valores menores são melhores)
4. Configure:
   - Título: "Comparação de Latência P95 entre Implementações"
   - Eixo X: "Serviços"
   - Eixo Y: "Latência P95 (milissegundos)"
5. Use cores diferentes para reativo (azul) vs imperativo (vermelho)
6. Inverta a ordem se necessário (menores valores no topo)

## Dicas Gerais:

1. **Cores Padronizadas:**
   - Reativo: Azul (#1976d2)
   - Imperativo: Vermelho (#c2185b)
   - Backend: Laranja (#f57c00)
   - Infraestrutura: Verde (#388e3c)

2. **Formatação:**
   - Use fonte Arial ou Times New Roman
   - Tamanho mínimo 10pt para textos
   - Títulos em negrito
   - Valores numéricos com casas decimais apropriadas

3. **Exportação:**
   - Salve como PNG ou JPEG com resolução alta (300 DPI)
   - Mantenha proporção adequada para impressão
   - Verifique se textos ficam legíveis no tamanho final

4. **Legendas:**
   - Sempre inclua legenda explicando cores
   - Indique unidades de medida
   - Adicione notas explicativas se necessário
