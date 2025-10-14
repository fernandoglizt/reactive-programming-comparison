# Figura 1: Arquitetura dos Microserviços

```mermaid
graph TB
    subgraph "Load Testing (K6)"
        K6[K6 Load Tester]
    end
    
    subgraph "Cloud Run Services"
        subgraph "Reactive Services"
            JR[Java Reactor<br/>Project Reactor<br/>Spring WebFlux]
            KF[Kotlin Flow<br/>Coroutines + Flow<br/>Spring WebFlux]
            GR[Go RxGo<br/>RxGo Library<br/>HTTP Server]
            PR[Python RxPY<br/>RxPY Library<br/>FastAPI]
        end
        
        subgraph "Imperative Services"
            JI[Java Imperative<br/>Virtual Threads<br/>Spring Boot]
            KI[Kotlin Imperative<br/>Coroutines<br/>Spring Boot]
            GI[Go Imperative<br/>Goroutines<br/>HTTP Server]
            PI[Python Imperative<br/>asyncio<br/>FastAPI]
        end
        
        subgraph "Backend Service"
            SI[Slow-IO Service<br/>Go HTTP Server<br/>Simulates I/O delays]
        end
    end
    
    subgraph "Google Cloud Platform"
        CR[Cloud Run<br/>1 vCPU, 512MB RAM<br/>250 concurrent requests]
        AR[Artifact Registry<br/>Docker Images]
        CM[Cloud Monitoring<br/>Metrics & Logs]
    end
    
    %% Load testing connections
    K6 --> JR
    K6 --> KF
    K6 --> GR
    K6 --> PR
    K6 --> JI
    K6 --> KI
    K6 --> GI
    K6 --> PI
    
    %% Service to backend connections
    JR -->|HTTP Async| SI
    KF -->|HTTP Async| SI
    GR -->|HTTP Async| SI
    PR -->|HTTP Async| SI
    JI -->|HTTP Sync| SI
    KI -->|HTTP Async| SI
    GI -->|HTTP Async| SI
    PI -->|HTTP Async| SI
    
    %% Infrastructure connections
    JR -.-> CR
    KF -.-> CR
    GR -.-> CR
    PR -.-> CR
    JI -.-> CR
    KI -.-> CR
    GI -.-> CR
    PI -.-> CR
    SI -.-> CR
    
    CR -.-> AR
    CR -.-> CM
    
    %% Styling
    classDef reactive fill:#e1f5fe,stroke:#01579b,stroke-width:2px
    classDef imperative fill:#f3e5f5,stroke:#4a148c,stroke-width:2px
    classDef backend fill:#fff3e0,stroke:#e65100,stroke-width:2px
    classDef infrastructure fill:#e8f5e8,stroke:#2e7d32,stroke-width:2px
    classDef testing fill:#ffebee,stroke:#c62828,stroke-width:2px
    
    class JR,KF,GR,PR reactive
    class JI,KI,GI,PI imperative
    class SI backend
    class CR,AR,CM infrastructure
    class K6 testing
```

## Descrição da Arquitetura

### Componentes Principais

**1. Serviços Reativos:**
- **Java Reactor**: Utiliza Project Reactor com Spring WebFlux para programação reativa
- **Kotlin Flow**: Implementa coroutines nativas com API Flow para streams reativos
- **Go RxGo**: Aplica biblioteca RxGo sobre goroutines para pipelines reativos
- **Python RxPY**: Usa RxPY (Reactive Extensions) para manipulação de streams

**2. Serviços Imperativos:**
- **Java Imperative**: Implementação tradicional com Virtual Threads (Java 21+)
- **Kotlin Imperative**: Usa coroutines para programação assíncrona imperativa
- **Go Imperative**: Aproveita goroutines nativas para concorrência
- **Python Imperative**: Utiliza asyncio para programação assíncrona

**3. Serviço Backend (Slow-IO):**
- Simula operações I/O com delays variáveis
- Implementado em Go com servidor HTTP simples
- Funciona como serviço downstream para todos os microserviços

### Fluxo de Teste

1. **K6 Load Tester** envia requisições simultâneas para todos os serviços
2. Cada **microserviço** processa requisições usando seu paradigma específico
3. Serviços fazem chamadas para **Slow-IO** (reativo: assíncrono, imperativo: síncrono)
4. **Cloud Run** gerencia escalabilidade e recursos
5. **Cloud Monitoring** coleta métricas de performance

### Métricas Coletadas

- **Throughput**: Eventos processados por segundo
- **Latência**: P50, P95, P99 de resposta
- **Uso de Recursos**: CPU e memória por serviço
- **Taxa de Erro**: Falhas e timeouts
- **Escalabilidade**: Comportamento sob diferentes cargas
