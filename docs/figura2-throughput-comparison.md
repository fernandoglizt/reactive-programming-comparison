# Figura 2: Comparação de Throughput entre Implementações Reativas e Imperativas

```mermaid
xychart-beta
    title "Throughput Médio por Implementação (eventos/segundo)"
    x-axis ["Java-R", "Kotlin-R", "Go-R", "Python-R", "Java-I", "Kotlin-I", "Go-I", "Python-I"]
    y-axis "Throughput (ev/s)" 0 --> 600
    bar [566.57, 560.87, 32.67, 35.35, 124.45, 128.27, 40.92, 40.08]
```

## Dados Utilizados

| Implementação | Paradigma | Throughput Médio (ev/s) |
|---------------|-----------|-------------------------|
| Java Reactor | Reativo | 566.57 |
| Kotlin Flow | Reativo | 560.87 |
| Go RxGo | Reativo | 32.67 |
| Python RxPY | Reativo | 35.35 |
| Java Imperative | Imperativo | 124.45 |
| Kotlin Imperative | Imperativo | 128.27 |
| Go Imperative | Imperativo | 40.92 |
| Python Imperative | Imperativo | 40.08 |

## Legenda da Figura 2

**Comparação de throughput (eventos/segundo) entre implementações reativas e imperativas por linguagem**

**Legenda dos rótulos:** Java-R (Java Reactor), Kotlin-R (Kotlin Flow), Go-R (Go RxGo), Python-R (Python RxPY), Java-I (Java Imperative), Kotlin-I (Kotlin Imperative), Go-I (Go Imperative), Python-I (Python Imperative)

A figura apresenta o throughput médio de cada implementação através de todos os cenários de teste, demonstrando:

- **Implementações Reativas**: Java Reactor (566.57 ev/s) e Kotlin Flow (560.87 ev/s) apresentam os melhores resultados de throughput
- **Implementações Imperativas**: Kotlin Imperative (128.27 ev/s) e Java Imperative (124.45 ev/s) mostram performance intermediária
- **Implementações Go**: RxGo (32.67 ev/s) apresenta throughput mais baixo, enquanto Go Imperative (40.92 ev/s) mostra performance ligeiramente melhor
- **Implementações Python**: RxPY (35.35 ev/s) e Imperative (40.08 ev/s) mostram valores de throughput similares

Os dados evidenciam a superioridade das implementações reativas em Java e Kotlin para cenários de alto throughput, enquanto as implementações Go e Python apresentam limitações independentemente do paradigma utilizado.
