# aws-terraform-lab-2026

[![Terraform](https://github.com/ArmandoSNHU/aws-terraform-lab-2026/actions/workflows/terraform.yml/badge.svg)](https://github.com/ArmandoSNHU/aws-terraform-lab-2026/actions/workflows/terraform.yml)

**Author:** Armando Gomez | Network & Systems Technician  
**GitHub:** [ArmandoSNHU](https://github.com/ArmandoSNHU)  
**Lab Started:** June 2026

---

## Overview

This lab demonstrates real-world AWS cloud infrastructure deployment using Terraform (Infrastructure as Code). Every resource in this lab is provisioned through Terraform — no manual clicking in the AWS console. This project covers IAM security, VPC networking, EC2 compute, S3 storage, and Security Groups.

---

## Skills Demonstrated

- AWS account security best practices (IAM, MFA, billing alerts)
- Infrastructure as Code (IaC) with Terraform
- VPC design — subnets, route tables, Internet Gateway
- EC2 instance deployment (Linux web server)
- S3 bucket provisioning and IAM role attachment
- Security Group configuration (firewall rules)
- AWS CLI configuration and credential management
- Git version control with structured commits

---

## Lab Structure

```
aws-terraform-lab-2026/
├── README.md
├── screenshots/
│   ├── 01-console-home.png
│   ├── 02-iam-user-create.png
│   ├── 03-iam-permissions.png
│   ├── 04-iam-review.png
│   ├── 05-iam-user-created.png
│   ├── 08-billing-alert.png
│   ├── 09-github-repo-created.png
│   ├── 10-terraform-installed.png
│   └── 11-aws-cli-installed.png
├── terraform/
│   ├── main.tf                    # VPC, IGW, subnet, SG, EC2, S3, IAM role
│   ├── variables.tf               # typed + validated inputs
│   ├── outputs.tf                 # web URL, bucket name, verification commands
│   ├── user_data.sh.tftpl         # nginx bootstrap + S3 write via instance profile
│   └── terraform.tfvars.example   # copy to terraform.tfvars (gitignored)
├── docs/
│   ├── part2-terraform-config.md
│   └── part3-vpc-ec2-s3.md
└── .github/workflows/terraform.yml  # fmt + validate + tfsec on every push
```

---

## Part 1 — AWS Account Setup ✅

**Goal:** Secure the AWS account and install required tools before any infrastructure is deployed.

### Steps Completed

| Step | Action | Screenshot |
|------|--------|------------|
| 1 | Logged into AWS Console | `01-console-home.png` |
| 2 | Created IAM user `mando-admin` | `02-iam-user-create.png` |
| 3 | Attached `AdministratorAccess` policy | `03-iam-permissions.png` |
| 4 | Reviewed and confirmed IAM user | `04-iam-review.png` |
| 5 | Set up Zero Spend billing alert | `08-billing-alert.png` |
| 6 | Installed Terraform v1.15.5 via Chocolatey | `10-terraform-installed.png` |
| 7 | Installed AWS CLI v2.34.64 via Chocolatey | `11-aws-cli-installed.png` |

### Security Best Practices Applied

- ✅ Never using the root account for day-to-day work
- ✅ IAM user created with least-privilege in mind
- ✅ MFA enabled on account
- ✅ Billing alert configured to catch unexpected charges
- ✅ Access keys stored locally only — never committed to repo
- ✅ Account ID redacted from all public screenshots

### Tools Installed

```
Terraform v1.15.5 (windows_amd64)
AWS CLI v2.34.64
Chocolatey v2.7.2
Git
```

---

## Part 2 — Terraform Configuration ✅

**Goal:** Define the whole environment as code, with inputs that fail safely.

- `terraform/main.tf` pins `required_version >= 1.5.0` and the AWS provider to `~> 5.0`, so a future major release cannot silently change behaviour.
- Every resource is tagged from one `locals` block (`Project`, `Environment`, `ManagedBy`, `Owner`) — one edit renames the entire environment.
- The AMI is resolved by a `data` lookup for the current Amazon Linux 2023 image rather than a hardcoded id that rots and breaks the apply months later.
- Inputs are **validated**, not just typed: CIDR blocks must parse, `environment` must be one of `dev|test|prod`, and `project_name` is constrained to characters legal in an S3 bucket name.

**The important one:** `my_ip_cidr` has *no default* and rejects `0.0.0.0/0`. A careless `apply` fails instead of publishing SSH to the internet.

```hcl
variable "my_ip_cidr" {
  type = string   # no default, on purpose
  validation {
    condition     = can(cidrhost(var.my_ip_cidr, 0)) && var.my_ip_cidr != "0.0.0.0/0"
    error_message = "Never expose SSH to the whole internet."
  }
}
```

---

## Part 3 — VPC + EC2 Deployment ✅

**Goal:** A reachable web tier, built entirely from code.

| Resource | Detail |
|---|---|
| VPC | `10.0.0.0/16`, DNS support + hostnames enabled |
| Internet Gateway | attached to the VPC |
| Public subnet | `10.0.1.0/24`, AZ chosen from a `data` lookup, auto-assign public IP |
| Route table | `0.0.0.0/0` → IGW, associated to the subnet |
| Security group | HTTP `80` from anywhere; SSH `22` **from `my_ip_cidr` only** |
| EC2 | Amazon Linux 2023, `t3.micro`, gp3 root volume **encrypted** |

Hardening applied at the instance:

- **IMDSv2 required** (`http_tokens = "required"`). IMDSv1 is the path SSRF attacks use to steal instance credentials; disabling it costs nothing.
- **Encrypted root volume.**
- `user_data_replace_on_change = true`, so editing the bootstrap script replaces the instance instead of leaving it silently drifted from the code.

nginx is installed and configured by `user_data.sh.tftpl`, rendered through `templatefile()` so the bucket name is injected at apply time rather than hardcoded.

---

## Part 4 — S3 + IAM Role ✅

**Goal:** Let the instance reach S3 with **no credentials stored on the box**.

The bucket is private by default and stays that way:

- `aws_s3_bucket_public_access_block` — all four blocks enabled
- `aws_s3_bucket_versioning` — enabled
- `aws_s3_bucket_server_side_encryption_configuration` — AES256
- A `random_id` suffix, because S3 bucket names are globally unique and a fixed name breaks for anyone else who clones this repo

Access is granted by an **IAM instance profile**, not access keys. The inline policy is scoped to this single bucket:

```hcl
statement {
  actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
  resources = ["${aws_s3_bucket.lab.arn}/*"]   # this bucket only
}
```

The managed `AmazonS3FullAccess` policy would have granted every bucket in the account — the classic over-permission mistake. On first boot the instance writes a marker object to S3 to prove the role works, using no stored credentials.

---

## Run it yourself

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars

# Set my_ip_cidr to your own address:
curl -s https://checkip.amazonaws.com

terraform init
terraform plan
terraform apply

# Verify
curl "$(terraform output -raw web_url)"
terraform destroy          # tear the lab down so it costs nothing
```

CI runs `terraform fmt -check`, `terraform init -backend=false`, `terraform validate` and a **tfsec** security scan on every push. No AWS credentials are used in CI and nothing is deployed there.

---

## Important Security Notes

> ⚠️ No AWS credentials, account IDs, access keys, or secret keys are stored in this repository.  
> All sensitive values use environment variables or are referenced via `terraform.tfvars` which is listed in `.gitignore`.

---

## Environment

| Component | Details |
|-----------|---------|
| OS | Windows 11 |
| Machine | Dell Aurora R8 |
| CPU | Intel i7-9700 |
| RAM | 16GB DDR4 |
| Cloud Provider | AWS |
| IaC Tool | Terraform v1.15.5 |
| CLI | AWS CLI v2.34.64 |

---

## Connect

- GitHub: [ArmandoSNHU](https://github.com/ArmandoSNHU)
- Lab: [IT Helpdesk Lab 2026](https://github.com/ArmandoSNHU/IT-helpdesk-lab-2026)