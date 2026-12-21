# Architecture (ECS Fargate + ALB + WAF)

```mermaid
flowchart TB
    DEV[Developer: git push / PR] --> GH

    subgraph GH[GitHub Actions CI/CD]
        direction TB
        G[6 gates: Gitleaks · Semgrep · Trivy FS · Checkov · pytest · Trivy image]
    end

    GH -. OIDC, no stored keys .-> OIDC[IAM OIDC role]
    GH --> ECR[(Amazon ECR\nscan-on-push)]

    subgraph VPC[VPC 10.0.0.0/16 · 2 AZs]
        direction TB
        WAF[AWS WAF\nmanaged rules + rate limit]
        subgraph PUB[Public subnets]
            ALB[Application Load Balancer]
            NAT[NAT gateway]
        end
        subgraph PRV[Private subnets]
            T1[Fargate task\nread-only · non-root]
            T2[Fargate task]
        end
    end

    USER[Internet] --> WAF --> ALB
    ALB --> T1 & T2
    ECR --> T1
    T1 -. egress .-> NAT
    SM[Secrets Manager] -. injected at runtime .-> T1
    T1 --> LOGS[CloudWatch Logs]
    VPC --> FLOW[VPC Flow Logs]

    subgraph MON[Account security]
        CT[CloudTrail]
        GD[GuardDuty]
        SH[Security Hub]
    end
    FLOW --> SH
    CT --> SH
    GD --> SH
```

## Request path

Internet → **WAF** (filters OWASP-style attacks + rate-limits by IP) → **ALB** in the
public subnets → **Fargate tasks** in the private subnets (reachable *only* from the ALB's
security group). Tasks have no public IP; their only egress is outbound HTTPS through the
**NAT gateway** to pull images from ECR and read the secret from Secrets Manager.

## Deploy path

Push to `main` → six gates run → image is built, CVE-scanned, pushed to ECR → the pipeline
registers a new **task-definition revision** with the new image digest and calls
`ecs update-service`, which does a rolling, zero-downtime replacement behind the ALB.
GitHub authenticates with short-lived **OIDC** tokens — there are no AWS keys anywhere.

## Why this over App Runner

App Runner hides the network. This variant makes the **security boundary explicit and
auditable**: a public edge (WAF + ALB), a private compute tier (Fargate in private
subnets), microsegmentation (security groups), and traffic audit (flow logs). That is the
defense-in-depth story a security reviewer wants to see — and it maps cleanly to
SC-7 / AC-4 (see [`compliance-mapping.md`](compliance-mapping.md)).

## Cost note

This variant costs more than App Runner while running — mainly the **NAT gateway**,
**ALB**, and **WAF** base fee. Budget a few dollars for a day of building + screenshots,
and run `terraform destroy` when done (see the README). Don't leave it running overnight.
