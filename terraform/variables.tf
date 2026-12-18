variable "aws_region" {
  description = "AWS region where CloudForge infrastructure will be deployed"
  type        = string
  default     = "eu-north-1"
}

variable "vpc_cidr" {
  description = "CIDR block for the CloudForge VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  description = "CIDR block for the CloudForge public subnet"
  type        = string
  default     = "10.0.1.0/24"
}

variable "project_name" {
  description = "Project name used for resource tags"
  type        = string
  default     = "cloudforge"
}

variable "instance_type" {
  description = "EC2 instance type for CloudForge"
  type        = string
  default     = "t3.micro"
}

variable "ssh_allowed_ip" {
  description = "Public IP allowed to SSH into CloudForge EC2"
  type        = string
  default     = "105.190.141.227/32"
}

variable "private_subnet_cidr" {
  description = "CIDR block for the two backend EC2 instances"
  type        = string
  default     = "10.0.2.0/24"
}

variable "backend_instance_type" {
  description = "Burstable x86 EC2 size for each backend service"
  type        = string
  default     = "t3.micro"
}

variable "github_ecr_role_name" {
  description = "Existing GitHub Actions IAM role that publishes CloudForge images"
  type        = string
  default     = "CloudForgeECRPushPolicy"
}
