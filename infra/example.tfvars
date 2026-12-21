# Copy to terraform.tfvars and edit. terraform.tfvars is gitignored.

aws_region   = "us-east-1"
project_name = "copious-devsecops-demo"

# Your GitHub repo, as "owner/repo". This is the ONLY repo allowed to deploy.
github_repo   = "YOUR_GITHUB_USERNAME/aws-devsecops-pipeline-ecs"
github_branch = "main"

# Networking / scale
vpc_cidr       = "10.0.0.0/16"
desired_count  = 1
waf_rate_limit = 1000

# Turn on while you capture Security Hub / GuardDuty screenshots. Low cost, not free.
enable_security_services = false
