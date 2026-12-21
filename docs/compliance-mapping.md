# NIST 800-53 Control Mapping (ECS Fargate variant)

Every control in this project maps to NIST SP 800-53 — the language federal /
defense-adjacent work runs on (FedRAMP, CMMC, and RMF all derive from it). This is
what turns "I built a pipeline" into "I implemented auditable security controls."

| # | What the project does | Tool / AWS service | NIST 800-53 control |
|---|------------------------|--------------------|---------------------|
| 1 | Block hardcoded secrets before merge | Gitleaks | IA-5, SA-15 |
| 2 | Static analysis of application code | Semgrep | SA-11, SA-15 |
| 3 | Scan dependencies for known CVEs | Trivy (filesystem) | RA-5, SI-2 |
| 4 | Scan infrastructure-as-code for misconfig | Checkov | CM-6, CM-2 |
| 5 | Scan the built image for CVEs | Trivy (image) + ECR scan | RA-5, SI-2 |
| 6 | No long-lived cloud keys in CI | GitHub OIDC → IAM role | IA-2, IA-5, AC-3 |
| 7 | Least-privilege deploy identity (repo+branch scoped) | IAM trust policy | AC-6, AC-3 |
| 8 | Run container as non-root, read-only root FS | Hardened Dockerfile + task def | CM-7, SC-2 |
| 9 | Secrets injected at runtime, never in the image | Secrets Manager → ECS | IA-5, SC-28 |
| 10 | **Network segmentation: tasks in private subnets** | VPC public/private subnets | SC-7, AC-4 |
| 11 | **Boundary protection / WAF (OWASP rules + rate limit)** | AWS WAF on the ALB | SC-7, SI-4 |
| 12 | **Security-group least privilege (tasks accept only ALB)** | Security groups | AC-4, SC-7 |
| 13 | **Network traffic audit** | VPC Flow Logs → CloudWatch | AU-12, SI-4 |
| 14 | Container/app telemetry | CloudWatch Logs + Container Insights | AU-2, SI-4 |
| 15 | Tamper-evident audit log of all API calls | CloudTrail (log file validation) | AU-2, AU-12, AU-9 |
| 16 | Continuous threat detection | GuardDuty | SI-4, IR-4 |
| 17 | Aggregated posture vs. AWS best practices | Security Hub (FSBP) | CA-7, RA-5 |
| 18 | Encryption at rest (images, logs, secrets, trail) | SSE across services | SC-28 |

**Rows 10–13 are what the App Runner version can't show** — a real network boundary
(public ALB, private tasks), a WAF enforcing it, security groups as microsegmentation,
and flow logs auditing the traffic. That is the "defense-in-depth" story.

**Known demo trade-off (be ready for the question):** the ALB serves **HTTP** because the
demo has no custom domain. Production satisfies **SC-8 (transmission confidentiality)** by
adding an ACM certificate + an HTTPS:443 listener with an HTTP→HTTPS redirect. Call this
out yourself in the post — showing you know the gap is more credible than hiding it.
