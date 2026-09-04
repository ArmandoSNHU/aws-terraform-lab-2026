###############################################################################
# aws-terraform-lab-2026 — core infrastructure
#
# Builds a minimal but complete public-subnet web tier:
#
#   VPC ─┬─ Internet Gateway
#        ├─ Public subnet  ─ route table ─> IGW
#        ├─ Security group  (SSH from my IP only, HTTP from anywhere)
#        ├─ EC2 web server  (Amazon Linux 2023, nginx via user_data)
#        └─ S3 bucket       (private, encrypted, versioned)
#              ^ reachable from EC2 through an IAM role — no keys on the box
#
# Everything is tagged through a single locals block so one edit renames the
# whole environment. Nothing here is clicked in the console.
###############################################################################

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.5"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = local.common_tags
  }
}

locals {
  name = "${var.project_name}-${var.environment}"

  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
    Owner       = var.owner
  }
}

# Always pull the current Amazon Linux 2023 AMI rather than pinning an id that
# rots and silently breaks the apply months later.
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

data "aws_availability_zones" "available" {
  state = "available"
}

###############################################################################
# Networking
###############################################################################

resource "aws_vpc" "main" {
  cidr_block = var.vpc_cidr

  # Both are required for the EC2 instance to resolve names and receive a
  # public DNS hostname.
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "${local.name}-vpc" }
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id
  tags   = { Name = "${local.name}-igw" }
}

resource "aws_subnet" "public" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.public_subnet_cidr
  availability_zone = data.aws_availability_zones.available.names[0]

  # Lab convenience: instances get a public IP automatically. In production
  # this belongs behind a NAT gateway in a private subnet instead.
  map_public_ip_on_launch = true

  tags = { Name = "${local.name}-public-subnet" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = { Name = "${local.name}-public-rt" }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

###############################################################################
# Security group
###############################################################################

resource "aws_security_group" "web" {
  name        = "${local.name}-web-sg"
  description = "HTTP from anywhere; SSH restricted to the operator's address"
  vpc_id      = aws_vpc.main.id

  tags = { Name = "${local.name}-web-sg" }
}

resource "aws_vpc_security_group_ingress_rule" "http" {
  security_group_id = aws_security_group.web.id
  description       = "HTTP from the internet"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

# SSH is deliberately NOT open to 0.0.0.0/0. var.my_ip_cidr has no default, so
# a careless apply fails rather than exposing port 22 to the whole internet.
resource "aws_vpc_security_group_ingress_rule" "ssh" {
  security_group_id = aws_security_group.web.id
  description       = "SSH from the operator's address only"
  cidr_ipv4         = var.my_ip_cidr
  from_port         = 22
  to_port           = 22
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "all" {
  security_group_id = aws_security_group.web.id
  description       = "Allow all outbound"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

###############################################################################
# S3 bucket
###############################################################################

# Random suffix because S3 bucket names are globally unique — without it the
# apply fails for anyone who clones this repo and runs it.
resource "random_id" "bucket_suffix" {
  byte_length = 4
}

resource "aws_s3_bucket" "lab" {
  bucket = "${local.name}-${random_id.bucket_suffix.hex}"
  tags   = { Name = "${local.name}-bucket" }
}

resource "aws_s3_bucket_public_access_block" "lab" {
  bucket = aws_s3_bucket.lab.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "lab" {
  bucket = aws_s3_bucket.lab.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "lab" {
  bucket = aws_s3_bucket.lab.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

###############################################################################
# IAM role — how the EC2 instance reaches S3 without stored credentials
###############################################################################

data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "ec2_s3" {
  name               = "${local.name}-ec2-s3-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
}

# Scoped to this one bucket. The managed AmazonS3FullAccess policy would grant
# every bucket in the account, which is the classic over-permission mistake.
data "aws_iam_policy_document" "s3_access" {
  statement {
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.lab.arn]
  }

  statement {
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = ["${aws_s3_bucket.lab.arn}/*"]
  }
}

resource "aws_iam_role_policy" "s3_access" {
  name   = "${local.name}-s3-access"
  role   = aws_iam_role.ec2_s3.id
  policy = data.aws_iam_policy_document.s3_access.json
}

resource "aws_iam_instance_profile" "ec2_s3" {
  name = "${local.name}-ec2-profile"
  role = aws_iam_role.ec2_s3.name
}

###############################################################################
# EC2 web server
###############################################################################

resource "aws_instance" "web" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.web.id]
  iam_instance_profile   = aws_iam_instance_profile.ec2_s3.name
  key_name               = var.key_name

  # IMDSv2 required. IMDSv1 is the path used by the SSRF attacks that leak
  # instance credentials, and turning it off costs nothing here.
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    volume_size = 8
    volume_type = "gp3"
    encrypted   = true
  }

  user_data = templatefile("${path.module}/user_data.sh.tftpl", {
    bucket_name = aws_s3_bucket.lab.id
    project     = local.name
  })

  # Re-run user_data if the script changes, so the instance is replaced instead
  # of silently drifting from the code.
  user_data_replace_on_change = true

  tags = { Name = "${local.name}-web" }
}
