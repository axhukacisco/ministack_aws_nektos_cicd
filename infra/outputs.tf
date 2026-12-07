output "environment" {
  description = "Environment deployed by this Terraform workspace."
  value       = var.env
}

output "vpc_id" {
  description = "ID of the VPC."
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "CIDR block of the VPC."
  value       = aws_vpc.main.cidr_block
}

output "public_subnet_id" {
  description = "ID of the public subnet."
  value       = aws_subnet.public.id
}

output "internet_gateway_id" {
  description = "ID of the Internet Gateway."
  value       = aws_internet_gateway.main.id
}

output "route_table_id" {
  description = "ID of the public route table."
  value       = aws_route_table.public.id
}

output "security_group_id" {
  description = "ID of the EC2 security group."
  value       = aws_security_group.vm.id
}

output "ec2_instance_id" {
  description = "ID of the EC2 instance."
  value       = aws_instance.vm.id
}

output "s3_bucket_name" {
  description = "Name of the application S3 bucket."
  value       = aws_s3_bucket.app_data.bucket
}

output "iam_role_name" {
  description = "Name of the EC2 IAM role."
  value       = aws_iam_role.vm.name
}
