# aws-terraform-lab-2026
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
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   └── terraform.tfvars.example
└── docs/
    ├── part1-aws-setup.md
    ├── part2-terraform-config.md
    ├── part3-vpc-ec2.md
    └── part4-s3-iam.md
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

## Part 2 — Terraform Configuration ⬜ (In Progress)

Coming soon — AWS CLI configuration, Terraform provider setup, and first `terraform init`.

---

## Part 3 — VPC + EC2 Deployment ⬜

Coming soon — VPC, public subnet, Internet Gateway, Security Group, and EC2 instance deployed via Terraform.

---

## Part 4 — S3 + IAM Role ⬜

Coming soon — S3 bucket provisioning and IAM role attached to EC2 instance.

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