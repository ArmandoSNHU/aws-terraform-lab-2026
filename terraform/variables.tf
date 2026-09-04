###############################################################################
# Input variables
#
# Anything with a default is a safe lab default. my_ip_cidr deliberately has
# NO default so a careless apply fails instead of opening SSH to the world.
###############################################################################

variable "aws_region" {
  description = "AWS region to deploy into."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Short project name; used as the prefix on every resource name."
  type        = string
  default     = "aws-lab"

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.project_name))
    error_message = "project_name must be lowercase letters, digits and hyphens (it becomes part of an S3 bucket name)."
  }
}

variable "environment" {
  description = "Environment name (dev, test, prod)."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "environment must be one of: dev, test, prod."
  }
}

variable "owner" {
  description = "Tag value identifying who owns these resources."
  type        = string
  default     = "Armando Gomez"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr must be a valid IPv4 CIDR block."
  }
}

variable "public_subnet_cidr" {
  description = "CIDR block for the public subnet; must sit inside vpc_cidr."
  type        = string
  default     = "10.0.1.0/24"

  validation {
    condition     = can(cidrhost(var.public_subnet_cidr, 0))
    error_message = "public_subnet_cidr must be a valid IPv4 CIDR block."
  }
}

variable "instance_type" {
  description = "EC2 instance type. t3.micro stays inside the free tier."
  type        = string
  default     = "t3.micro"
}

# Optional. Without a key pair the instance still boots and serves HTTP, but
# you cannot SSH in — so the ssh_command output says so rather than printing a
# command that silently fails.
variable "key_name" {
  description = "Name of an existing EC2 key pair for SSH. Leave null to deploy without SSH access."
  type        = string
  default     = null
}

# No default on purpose. Terraform will prompt (or fail in CI) rather than let
# someone accidentally publish port 22 to 0.0.0.0/0.
variable "my_ip_cidr" {
  description = "Your public IP in CIDR form for SSH access, e.g. 203.0.113.4/32. Find it with: curl -s https://checkip.amazonaws.com"
  type        = string

  validation {
    condition     = can(cidrhost(var.my_ip_cidr, 0)) && var.my_ip_cidr != "0.0.0.0/0"
    error_message = "my_ip_cidr must be a valid CIDR and must not be 0.0.0.0/0 — never expose SSH to the whole internet."
  }
}
