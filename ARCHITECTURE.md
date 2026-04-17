# Architecture Diagrams

## 1. High-Level System Architecture

```mermaid
flowchart TB
    subgraph Users
        DEV[Developer]
        ENDUSER[End Users]
    end

    subgraph "Source Control"
        GH[GitHub Repository]
    end

    subgraph "CI/CD Pipelines"
        JENKINS[Jenkins Server]
        GHA[GitHub Actions]
    end

    subgraph "Container Registry"
        ECR[Amazon ECR]
    end

    subgraph "AWS Cloud"
        subgraph VPC ["VPC (10.0.0.0/16)"]
            subgraph PublicSubnets ["Public Subnets"]
                ALB[Application Load Balancer]
                NAT[NAT Gateway]
            end
            subgraph PrivateSubnets ["Private Subnets"]
                subgraph EKS ["EKS Cluster"]
                    SVC[K8s Service]
                    DEP[Deployment<br/>3 Pods]
                    HPA[HPA Autoscaler]
                end
            end
            subgraph DatabaseSubnets ["Database Subnets"]
                RDS[(RDS PostgreSQL)]
            end
        end
        S3[(S3 Bucket<br/>Artifacts)]
    end

    subgraph "Monitoring"
        PROM[Prometheus]
        GRAF[Grafana]
    end

    DEV -->|git push| GH
    GH -->|webhook| JENKINS
    GH -->|trigger| GHA
    JENKINS -->|build & push| ECR
    GHA -->|build & push| ECR
    JENKINS -->|kubectl deploy| EKS
    GHA -->|kubectl deploy| EKS
    ECR -->|pull image| DEP
    ENDUSER -->|HTTPS| ALB
    ALB --> SVC --> DEP
    DEP --> RDS
    DEP -->|metrics /metrics| PROM
    PROM --> GRAF
    HPA -->|scale| DEP
```

## 2. CI/CD Pipeline Flow

```mermaid
flowchart LR
    A[Developer<br/>git push] --> B[GitHub]
    B --> C{Trigger}
    C -->|webhook| D[Jenkins Pipeline]
    C -->|on push/PR| E[GitHub Actions]

    subgraph Jenkins ["Jenkins Pipeline"]
        D --> D1[Checkout]
        D1 --> D2[Install Deps]
        D2 --> D3[Run Tests]
        D3 --> D4[Build Image]
        D4 --> D5[Trivy Scan]
        D5 --> D6[Push to ECR]
        D6 --> D7[Deploy to EKS]
        D7 --> D8[Smoke Test]
    end

    subgraph GHA ["GitHub Actions"]
        E --> E1[Test & Lint]
        E1 --> E2[Build Image]
        E2 --> E3[Trivy Scan]
        E3 --> E4[Push to ECR]
        E4 --> E5[Deploy to EKS]
        E5 --> E6[Smoke Test]
    end
```

## 3. AWS Network Architecture

```mermaid
flowchart TB
    INET[Internet] --> IGW[Internet Gateway]

    subgraph VPC ["VPC 10.0.0.0/16"]
        IGW --> PUB1["Public Subnet<br/>10.0.1.0/24<br/>AZ-a"]
        IGW --> PUB2["Public Subnet<br/>10.0.2.0/24<br/>AZ-b"]

        PUB1 --> NAT1[NAT GW 1]
        PUB2 --> NAT2[NAT GW 2]

        NAT1 --> PRIV1["Private Subnet<br/>10.0.10.0/24<br/>AZ-a"]
        NAT2 --> PRIV2["Private Subnet<br/>10.0.20.0/24<br/>AZ-b"]

        PRIV1 --> DB1["DB Subnet<br/>10.0.100.0/24<br/>AZ-a"]
        PRIV2 --> DB2["DB Subnet<br/>10.0.200.0/24<br/>AZ-b"]

        subgraph EKS ["EKS Node Groups"]
            PRIV1 --- NODE1[Worker Node 1]
            PRIV2 --- NODE2[Worker Node 2]
        end

        subgraph RDS ["RDS Multi-AZ"]
            DB1 --- PRIMARY[(Primary)]
            DB2 --- STANDBY[(Standby)]
        end
    end

    PUB1 --- ALB[ALB]
    PUB2 --- ALB
    ALB --> NODE1
    ALB --> NODE2
```

## 4. Monitoring Architecture

```mermaid
flowchart LR
    subgraph EKS ["EKS Cluster"]
        APP[App Pods<br/>/metrics]
        NS[Node Exporter]
        KSM[Kube-State-Metrics]
    end

    subgraph MonitoringStack ["Monitoring Namespace"]
        PROM[Prometheus<br/>Scrapes every 15s]
        AM[Alertmanager]
        GRAF[Grafana]
    end

    APP -->|scrape| PROM
    NS -->|scrape| PROM
    KSM -->|scrape| PROM
    PROM -->|evaluate rules| AM
    PROM -->|data source| GRAF
    AM -->|notify| SLACK[Slack]
    AM -->|notify| EMAIL[Email]

    GRAF -->|dashboards| USER[Operator]
```

## 5. Terraform Module Dependency

```mermaid
flowchart TB
    MAIN["main.tf<br/>(orchestrator)"] --> VPC_MOD[VPC Module]
    MAIN --> ECR_MOD[ECR Module]
    MAIN --> S3_MOD[S3 Module]
    VPC_MOD --> EKS_MOD[EKS Module]
    VPC_MOD --> RDS_MOD[RDS Module]

    VPC_MOD -->|vpc_id, subnet_ids| EKS_MOD
    VPC_MOD -->|vpc_id, db_subnet_ids| RDS_MOD

    subgraph Outputs
        EKS_MOD -->|cluster_endpoint<br/>cluster_name| O1[EKS Outputs]
        RDS_MOD -->|db_endpoint| O2[RDS Outputs]
        ECR_MOD -->|repo_url| O3[ECR Outputs]
        S3_MOD -->|bucket_name| O4[S3 Outputs]
        VPC_MOD -->|vpc_id<br/>subnet_ids| O5[VPC Outputs]
    end
```

## 6. Docker Build Flow

```mermaid
flowchart LR
    SRC[Source Code] --> STAGE1["Stage 1: Builder<br/>node:20-alpine<br/>npm ci"]
    STAGE1 --> STAGE2["Stage 2: Production<br/>node:20-alpine<br/>Copy node_modules"]
    STAGE2 --> IMG["Final Image<br/>~120 MB<br/>Non-root user<br/>Healthcheck"]
    IMG --> ECR[Push to ECR]
```

## 7. Request Flow (End-to-End)

```mermaid
sequenceDiagram
    participant U as User
    participant ALB as AWS ALB
    participant ING as K8s Ingress
    participant SVC as K8s Service
    participant POD as App Pod
    participant DB as RDS PostgreSQL

    U->>ALB: HTTPS Request
    ALB->>ING: Forward (port 80)
    ING->>SVC: Route to service
    SVC->>POD: Load balance to pod
    POD->>DB: SQL Query
    DB-->>POD: Result
    POD-->>SVC: JSON Response
    SVC-->>ING: Response
    ING-->>ALB: Response
    ALB-->>U: HTTPS Response
```
