# Screenshots

Drop LinkedIn / portfolio screenshots here. Suggested files (any you capture):

| File | What it shows | Where to capture |
|------|---------------|------------------|
| `01-pipeline-success.png` | All six gates green → deploy (the hero shot) | GitHub Actions → latest green run → Summary |
| `02-live-app.png` | Live JSON at the ALB URL (`secret_loaded:true`) | Browser → the ALB URL `/` |
| `03-architecture.png` | Architecture diagram | `docs/architecture.md` rendered on GitHub |
| `04-ecs-service-healthy.png` | 1/1 tasks running, healthy | AWS Console → ECS → cluster/service |
| `05-oidc-no-keys.png` | No stored AWS keys (OIDC only) | Repo Settings → Secrets, or the deploy job's OIDC step |
| `06-waf-web-acl.png` | WAF rules on the ALB | AWS Console → WAF → `copious-devsecops-ecs-waf` |
| `07-waf-403.png` *(bonus)* | WAF blocking an attack request | `curl` an attack-looking request → 403 |
| `08-gate-blocked.png` *(bonus)* | A gate failing a bad PR (merge blocked) | PR with a planted vuln → red check |

Capture on Windows with `Win`+`PrtScn` (auto-saves to `Pictures\Screenshots`) or
`Win`+`Shift`+`S` then save from the Snipping Tool toast.
