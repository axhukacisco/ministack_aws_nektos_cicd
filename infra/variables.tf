variable "env" {
  description = "Deployment environment."
  type        = string

  validation {
    condition     = contains(["test", "dev", "prod"], var.env)
    error_message = "env must be one of: test, dev, prod."
  }
}

variable "aws_region" {
  description = "AWS region used by the provider and MiniStack."
  type        = string
  default     = "us-east-1"
}

variable "vpc_cidr" {
  description = "IPv4 CIDR range for the VPC."
  type        = string

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr must be a valid IPv4 CIDR block."
  }
}

variable "subnet_cidr" {
  description = "IPv4 CIDR range for the public subnet."
  type        = string

  validation {
    condition     = can(cidrhost(var.subnet_cidr, 0))
    error_message = "subnet_cidr must be a valid IPv4 CIDR block."
  }
}

variable "ami_id" {
  description = "AMI identifier accepted by the MiniStack EC2 emulator."
  type        = string
  default     = "ami-00000001"
}

variable "instance_type" {
  description = "EC2 instance type to emulate."
  type        = string
  default     = "t3.micro"
}

variable "ssh_ingress_cidr" {
  description = "IPv4 CIDR allowed to connect to SSH. Restrict this in real AWS."
  type        = string
  default     = "127.0.0.1/32"

  validation {
    condition     = can(cidrhost(var.ssh_ingress_cidr, 0))
    error_message = "ssh_ingress_cidr must be a valid IPv4 CIDR block."
  }
}
