# Secure CI/CD Pipeline on AWS — ECS Fargate + ALB + WAF (DevSecOps)

A production-shaped DevSecOps environment: a containerized API shipped to **AWS ECS
Fargate** behind an **Application Load Balancer** and **AWS WAF**, through a GitHub Actions
pipeline that enforces **six security gates** and deploys with **keyless OIDC** (no stored
AWS keys). Tasks run in **private subnets**; the WAF + ALB are the only public edge. Every
control maps to **NIST 800-53** ([`docs/compliance-mapping.md`](docs/compliance-mapping.md)).

> This is the "defense-in-depth" sibling of the App Runner version — it exposes a real
> network boundary (public ALB, private Fargate), a WAF enforcing it, security-group
> microsegmentation, and VPC flow logs. Architecture: [`docs/architecture.md`](docs/architecture.md).

---

## The resume line

> *Built a cloud-native DevSecOps pipeline on AWS: shift-left security gates (Gitleaks,
> Semgrep, Trivy, Checkov) in GitHub Actions, keyless OIDC deploys to ECS Fargate running
> in private subnets behind an ALB + AWS WAF, provisioned end-to-end with Terraform
> (VPC, IAM least-privilege, flow logs), with CloudTrail/GuardDuty/Security Hub monitoring
> — mapped to NIST 800-53.*

**Skills:** AWS (VPC, ECS Fargate, ALB, WAF, ECR, IAM/OIDC, Secrets Manager, CloudWatch,
GuardDuty, Security Hub, CloudTrail) · Terraform · Docker hardening · network segmentation ·
SAST/SCA/secret/IaC/image scanning · least privilege · compliance mapping.

---

## Cost & safety ⚠️

This variant costs **more than App Runner while running** — mainly the **NAT gateway**,
**ALB**, and **WAF** base fee (together roughly $0.07–0.10/hour), plus a little Fargate.

- Budget **a few dollars for a day** of building + screenshots.
- **Run `terraform destroy` when you're done** (Phase 8). Don't leave it running overnight.
- Set a billing alarm first (Phase 0). GuardDuty/Security Hub/CloudTrail stay **off**
  (`enable_security_services = false`) until you want the monitoring screenshots.

---

## Prerequisites

Same as the App Runner version: AWS account + AWS CLI v2, Terraform ≥ 1.6, Docker,
Git + GitHub, Python 3.12. `jq` is used by the pipeline (preinstalled on GitHub runners).

```powershell
aws configure
```

## Repo layout

```
aws-devsecops-pipeline-ecs/
├─ app/                     # Flask API + tests (secret_loaded flag proves runtime injection)
├─ Dockerfile              # non-root, read-only-root-ready, gunicorn
├─ infra/
│  ├─ network.tf           # VPC, public/private subnets, NAT, routes, flow logs
│  ├─ main.tf              # ECR, ECS cluster/task/service, ALB, SGs, IAM, OIDC, secrets
│  ├─ waf.tf               # WAFv2 WebACL + ALB association
│  ├─ security.tf          # GuardDuty / Security Hub / CloudTrail (toggle)
│  └─ variables.tf outputs.tf versions.tf example.tfvars
├─ .github/workflows/pipeline.yml
├─ .checkov.yaml
└─ docs/architecture.md  docs/compliance-mapping.md  LINKEDIN.md
```

---

## Phase 0 — Guardrails (5 min)

AWS console → **Billing → Budgets** → create a **$10 monthly budget** with an 80% email
alert. Pick a region (`us-east-1` used throughout) and stay consistent.

## Phase 1 — Run locally (10 min)

```powershell
cd aws-devsecops-pipeline-ecs
python -m venv .venv; .\.venv\Scripts\Activate.ps1
pip install -r app/requirements.txt pytest
pytest -q app
docker build -t devsecops-demo:local .
docker run --rm -p 8080:8080 devsecops-demo:local
```

Visit http://localhost:8080/ and `/health`. **📸** the app + `docker build`.

## Phase 2 — Push to GitHub (5 min)

Create a **public** repo `aws-devsecops-pipeline-ecs`, then:

```powershell
git init
git add .
git commit -m "Initial ECS Fargate DevSecOps pipeline"
git branch -M main
git remote add origin https://github.com/YOUR_USERNAME/aws-devsecops-pipeline-ecs.git
git push -u origin main
```

The five security gates run and pass; the deploy job fails (no AWS secret yet) — expected.

## Phase 3 — Provision AWS (one apply, ~5 min)

```powershell
cd infra
Copy-Item example.tfvars terraform.tfvars
# edit terraform.tfvars: set github_repo = "YOUR_USERNAME/aws-devsecops-pipeline-ecs"
terraform init
terraform validate
terraform apply
```

Unlike the App Runner version, this is a **single apply** — VPC, ECR, ALB, WAF, the OIDC
role, and the ECS service all come up at once. The service will try to start a task and
**fail to pull `:latest` (it doesn't exist yet) — that's expected.** The first pipeline run
fixes it. Note the outputs: `app_url`, `github_actions_role_arn`.

## Phase 4 — Wire up keyless deploys (5 min)

GitHub → repo → **Settings → Secrets and variables → Actions** → add one secret:

| Secret | Value |
|--------|-------|
| `AWS_DEPLOY_ROLE_ARN` | `github_actions_role_arn` output |

> The ECS cluster/service/task-family names are set in the workflow's `env:` block and match
> the default `project_name`. If you changed `project_name`, update those env values too.
> There is **no AWS access key** anywhere — that's the point.

## Phase 5 — Deploy (10 min)

Bump `APP_VERSION` in `app/app.py` to `1.1.0`, then:

```powershell
git commit -am "Trigger full pipeline"
git push
```

**Actions** tab: all six gates pass → image built, CVE-scanned, pushed → the pipeline
registers a new task-def revision and rolls the service (`aws ecs wait services-stable`).
When it's green, open `app_url` — you should see `"secret_loaded": true` (the secret was
injected from Secrets Manager at runtime).

**📸** the full green 6-job pipeline. **📸** the ECS service with a healthy task + the ALB
target group "healthy". **📸** the live `app_url` JSON.

## Phase 6 — Prove the gates work (the best content) (15 min)

On a throwaway branch (`git checkout -b break-it`) so `main` stays clean:

- **Secret scan:** add `AWS_SECRET_ACCESS_KEY = "AKIA...FAKE..."` → Gitleaks fails. **📸**
- **Dependency scan:** set `Flask==0.12.2` in `app/requirements.txt` → Trivy lists the CVE
  and fails. **📸**
- **IaC scan:** in `infra/main.tf`, set the task SG ingress `cidr_blocks = ["0.0.0.0/0"]`
  instead of the ALB SG → Checkov fails with the control ID. **📸**

Open a PR → checks go red and block the merge. Capture it, then close the PR / delete the
branch and **revert every change**.

## Phase 7 — See the WAF and runtime security (10 min)

With the app live, trigger the WAF from your terminal (replace with your `app_url`):

```powershell
# A cross-site-scripting-looking request → AWS WAF returns 403 Forbidden
curl.exe -i "http://YOUR_ALB_DNS/?q=<script>alert(1)</script>"
```

A normal request returns 200; the attack-looking one returns **403** from the WAF. **📸**

Then enable monitoring for the dashboards:

```powershell
cd infra
terraform apply -var="enable_security_services=true"
```

Give it a few minutes, then screenshot **Security Hub** (FSBP posture), **GuardDuty**
(enabled), **CloudTrail** (log file validation on), and **VPC → Flow Logs**.

## Phase 8 — Tear it down (5 min)

```powershell
cd infra
terraform destroy
```

If `destroy` stalls on the ENIs/NAT, wait a minute and re-run (ECS tasks take a moment to
drain). Confirm in **Billing** that the NAT gateway and ALB are gone. Disable
GuardDuty/Security Hub in the console if Terraform leaves them (they're account-level).

---

## Screenshot shot-list (for the post)

1. The green 6-job pipeline graph. ← hero
2. A gate catching a real issue (red check + the CVE/secret name).
3. The **WAF returning 403** on an attack-looking request.
4. ECS service healthy + ALB target group healthy.
5. The architecture diagram (in `docs/` / the one generated in chat).
6. Security Hub posture + GitHub Secrets showing only an ARN ("no AWS keys — OIDC").

Post drafts and captions: [`LINKEDIN.md`](LINKEDIN.md).

---

## Troubleshooting

- **ECS task won't start / "CannotPullContainerError"** before the first deploy — expected;
  `:latest` doesn't exist until the pipeline pushes it. After a successful pipeline run the
  task becomes healthy.
- **Targets unhealthy after deploy** — check the container listens on `8080` and
  `/health` returns 200; look at the task's CloudWatch logs (`/ecs/<project>`).
- **`terraform destroy` fails on the VPC** — a leftover ENI from a draining task; wait ~2
  min and re-run.
- **OIDC `AssumeRoleWithWebIdentity` denied** — `github_repo` must exactly match
  `owner/repo`; the deploy job only runs on `main` (the trust policy is branch-scoped).
- **Checkov fails on a check not in `.checkov.yaml`** — read it; fix the Terraform
  (preferred) or add the ID with a justification.

## Extending it (next steps to mention in the post)

- Add an **ACM certificate + HTTPS:443 listener** with HTTP→HTTPS redirect (satisfies SC-8).
- Add **OWASP ZAP** as a DAST stage against the running ALB URL.
- Enable **WAF logging** to CloudWatch/Firehose and alarm on blocked spikes.
- Autoscale the ECS service on CPU/ALB request count.
- Sign images with **cosign** and verify at deploy (supply-chain / SLSA).
