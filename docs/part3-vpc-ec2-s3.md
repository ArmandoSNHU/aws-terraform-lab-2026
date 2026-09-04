# Part 3 — VPC, EC2 and S3

## The shape

```
Internet
   │
   ▼
Internet Gateway
   │
VPC 10.0.0.0/16
   │
   └── Public subnet 10.0.1.0/24  (route 0.0.0.0/0 → IGW)
         │
         └── EC2  Amazon Linux 2023, nginx
               │  security group: :80 from anywhere, :22 from my IP only
               │  IAM instance profile ──► S3 bucket (private, encrypted, versioned)
               ▼
            no credentials stored on the host
```

## Networking

Four resources make a subnet actually reachable, and missing any one of them is the usual reason a new instance is unreachable:

1. `aws_vpc` — with `enable_dns_support` **and** `enable_dns_hostnames`. Without both, the instance cannot resolve names or receive a public DNS name.
2. `aws_internet_gateway` — attached to the VPC.
3. `aws_route_table` — with a `0.0.0.0/0` route pointing at the IGW.
4. `aws_route_table_association` — binding that table to the subnet. **This is the step people forget.** The route table exists, looks correct in the console, and traffic still goes nowhere because nothing is associated with it.

## Security group

Written as separate rule resources (`aws_vpc_security_group_ingress_rule`) rather than inline blocks. The AWS provider v5 style makes each rule independently addressable in state, so changing one does not force the whole group to be recreated.

| Direction | Port | Source | Why |
|---|---|---|---|
| in | 80 | `0.0.0.0/0` | it is a public web server |
| in | 22 | `var.my_ip_cidr` | SSH is for the operator, not the internet |
| out | all | `0.0.0.0/0` | package installs and S3 calls |

## Instance hardening

```hcl
metadata_options {
  http_endpoint = "enabled"
  http_tokens   = "required"     # IMDSv2 only
}

root_block_device {
  volume_size = 8
  volume_type = "gp3"
  encrypted   = true
}
```

**IMDSv2 is the one worth understanding.** The instance metadata service at `169.254.169.254` hands out temporary IAM credentials. Under IMDSv1 a single unauthenticated GET returns them — so any server-side request forgery bug in a web app running on the box leaks the instance's AWS credentials. IMDSv2 requires a PUT to obtain a session token first, which a simple SSRF cannot perform. Requiring it is one line and closes a well-known credential-theft path.

## S3 without credentials on the box

The bucket is locked down on creation:

- public access block — all four settings on
- versioning — enabled, so an overwrite or delete is recoverable
- server-side encryption — AES256
- name suffixed with `random_id`, because bucket names are globally unique; a fixed name means anyone else cloning the repo gets a name collision

Access comes from an **IAM instance profile**. The trust policy lets EC2 assume the role, and the inline policy is scoped to this bucket only:

```hcl
statement {
  actions   = ["s3:ListBucket"]
  resources = [aws_s3_bucket.lab.arn]        # the bucket
}
statement {
  actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
  resources = ["${aws_s3_bucket.lab.arn}/*"] # objects in it
}
```

Attaching the managed `AmazonS3FullAccess` policy would have been one line shorter and granted access to **every bucket in the account**. Scoping to one bucket ARN is the difference between least privilege and a blast radius.

## Proving it works

The bootstrap script writes a marker object to S3 on first boot. If that object appears, the role chain is correct end to end and no access keys exist anywhere on the instance.

```bash
terraform apply
curl "$(terraform output -raw web_url)"          # nginx page renders

# On the instance — note there is no `aws configure`, no keys:
aws s3 ls "s3://$(terraform output -raw s3_bucket_name)/boot-markers/"
```

## Tear it down

```bash
terraform destroy
```

The lab is designed to be destroyed. Everything is `t3.micro` and free-tier sized, but leaving an EC2 instance running is how a learning account produces a surprise bill.
