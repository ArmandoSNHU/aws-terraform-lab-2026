# Part 2 — Terraform Configuration

## Goal

Define the whole environment as code so it can be created, destroyed and recreated identically — and make the inputs fail safely when someone gets them wrong.

## Provider and version pinning

```hcl
terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws    = { source = "hashicorp/aws",    version = "~> 5.0" }
    random = { source = "hashicorp/random", version = "~> 3.5" }
  }
}
```

`~> 5.0` accepts 5.x patches and minors but refuses 6.0. Provider majors introduce breaking schema changes; without a pin, a `terraform init` months later can fail on code that has not been touched.

## Tagging from one place

```hcl
locals {
  name = "${var.project_name}-${var.environment}"
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
    Owner       = var.owner
  }
}

provider "aws" {
  default_tags { tags = local.common_tags }
}
```

`default_tags` applies these to every resource the provider creates. In a real account this is how you answer "what is this thing and who owns it" six months later, and how finance attributes cost.

## Data lookups instead of hardcoded ids

```hcl
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]
  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}
```

A hardcoded `ami-0abc123...` is region-specific and gets deprecated. The lookup keeps the config portable across regions and current over time. The same reasoning applies to `data.aws_availability_zones` for subnet placement.

## Validation is the point

Typed variables catch *shape* errors. Validation blocks catch *dangerous* ones.

```hcl
variable "environment" {
  type    = string
  default = "dev"
  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "environment must be one of: dev, test, prod."
  }
}

variable "my_ip_cidr" {
  type = string          # deliberately NO default
  validation {
    condition     = can(cidrhost(var.my_ip_cidr, 0)) && var.my_ip_cidr != "0.0.0.0/0"
    error_message = "Never expose SSH to the whole internet."
  }
}
```

`my_ip_cidr` is the one that matters. With no default, Terraform prompts interactively or fails in CI. Combined with the `0.0.0.0/0` rejection, there is no path where a distracted `terraform apply` leaves port 22 open to the internet — which is how lab instances get compromised within hours.

## Secrets never enter the repo

`.gitignore` excludes:

- `*.tfstate` and `*.tfstate.*` — **state files contain resource attributes in plain text** and can include secrets. This is the most commonly leaked file in Terraform repos.
- `terraform.tfvars` — holds the operator's real public IP.
- `.terraform/`, `*.pem`, `*.key`, `.env`.

`terraform.tfvars.example` is committed instead, with placeholder values and the command to find your own IP.

## Verify

```bash
cd terraform
terraform fmt -check -recursive     # formatting
terraform init -backend=false       # providers, no credentials needed
terraform validate                  # syntax + schema + references
```

All three run in CI on every push, so a broken config cannot sit unnoticed in the default branch.
