###############################################################################
# Outputs — what you need after `terraform apply` to verify the lab works.
###############################################################################

output "web_url" {
  description = "Open this in a browser to confirm nginx is serving."
  value       = "http://${aws_instance.web.public_ip}"
}

output "ssh_command" {
  description = "SSH command, or a note explaining why SSH is unavailable."
  value       = var.key_name == null ? "SSH unavailable: no key pair. Set key_name in terraform.tfvars to enable it." : "ssh -i ~/.ssh/${var.key_name}.pem ec2-user@${aws_instance.web.public_ip}"
}

output "instance_id" {
  description = "EC2 instance id, for AWS CLI and console lookups."
  value       = aws_instance.web.id
}

output "instance_public_ip" {
  description = "Public IPv4 address of the web server."
  value       = aws_instance.web.public_ip
}

output "s3_bucket_name" {
  description = "Generated S3 bucket name (includes a random suffix for global uniqueness)."
  value       = aws_s3_bucket.lab.id
}

output "vpc_id" {
  description = "VPC id."
  value       = aws_vpc.main.id
}

output "verify_s3_from_instance" {
  description = "Run this ON the instance to prove the IAM role works with no stored credentials."
  value       = "aws s3 ls s3://${aws_s3_bucket.lab.id}"
}
