# Figura 1: Arquitetura dos Microserviços - Versão Simplificada para o Artigo

```mermaid
graph TB
    subgraph "K6 Load Tester"
        K6[5 cenários de carga<br/>small → xxlarge]
    end
    
    subgraph "Microserviços (Cloud Run)"
        subgraph "Reativo"
            JR[Java<br/>Reactor]
            KF[Kotlin<br/>Flow]
            GR[Go<br/>RxGo]
            PR[Python<br/>RxPY]
        end
        
        subgraph "Imperativo"
            JI[Java<br/>Virtual Threads]
            KI[Kotlin<br/>Coroutines]
            GI[Go<br/>Goroutines]
            PI[Python<br/>asyncio]
        end
    end
    
    subgraph "Backend"
        SI[Slow-IO Service<br/>Simula I/O delays]
    end
    
    K6 --> JR
    K6 --> KF
    K6 --> GR
    K6 --> PR
    K6 --> JI
    K6 --> KI
    K6 --> GI
    K6 --> PI
    
    JR --> SI
    KF --> SI
    GR --> SI
    PR --> SI
    JI --> SI
    KI --> SI
    GI --> SI
    PI --> SI
    
    classDef reactive fill:#e3f2fd,stroke:#1976d2,stroke-width:2px
    classDef imperative fill:#fce4ec,stroke:#c2185b,stroke-width:2px
    classDef backend fill:#fff8e1,stroke:#f57c00,stroke-width:2px
    classDef testing fill:#ffebee,stroke:#d32f2f,stroke-width:2px
    
    class JR,KF,GR,PR reactive
    class JI,KI,GI,PI imperative
    class SI backend
    class K6 testing
```

## Legenda da Figura 1

**Arquitetura dos microserviços implementados para comparação entre paradigmas reativo e imperativo**

A figura apresenta a arquitetura experimental utilizada no estudo comparativo, demonstrando:

- **Teste de Carga**: Ferramenta K6 executando 5 cenários progressivos (small, medium, large, xlarge, xxlarge)
- **Microserviços Reativos**: Implementações utilizando Project Reactor (Java), Flow (Kotlin), RxGo (Go) e RxPY (Python)
- **Microserviços Imperativos**: Implementações com Virtual Threads (Java), coroutines (Kotlin), goroutines (Go) e asyncio (Python)
- **Serviço Backend**: Slow-IO implementado em Go para simular operações I/O com delays controlados

Cada microserviço recebe requisições do load tester, processa dados em lote e realiza chamadas assíncronas para o serviço backend. A diferença entre os paradigmas está no modelo de processamento de dados (fluxos reativos vs processamento tradicional), sendo monitorado quanto ao throughput, latência e uso de recursos.
