terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

resource "aws_vpc" "cloudforge_vpc" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.project_name}-vpc"
  }
}

resource "aws_subnet" "cloudforge_public_subnet" {
  vpc_id                  = aws_vpc.cloudforge_vpc.id
  cidr_block              = var.public_subnet_cidr
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project_name}-public-subnet"
  }
}

resource "aws_internet_gateway" "cloudforge_igw" {
  vpc_id = aws_vpc.cloudforge_vpc.id

  tags = {
    Name = "${var.project_name}-igw"
  }
}

resource "aws_route_table" "cloudforge_public_rt" {
  vpc_id = aws_vpc.cloudforge_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.cloudforge_igw.id
  }

  tags = {
    Name = "${var.project_name}-public-rt"
  }
}

resource "aws_route_table_association" "cloudforge_public_rt_association" {
  subnet_id      = aws_subnet.cloudforge_public_subnet.id
  route_table_id = aws_route_table.cloudforge_public_rt.id
}

resource "aws_security_group" "cloudforge_sg" {
  name        = "${var.project_name}-sg"
  description = "Security group for CloudForge EC2"
  vpc_id      = aws_vpc.cloudforge_vpc.id

  ingress {
    description = "Allow HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Allow SSH for Ansible"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ssh_allowed_ip]
  }

  ingress {
    description = "Forward HTTPS from the private subnet"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.private_subnet_cidr]
  }

  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-sg"
  }
}

data "aws_ami" "amazon_linux" {
  most_recent = false
  owners      = ["amazon"]

  filter {
    name   = "image-id"
    values = ["ami-01e082ac2f79f3918"]
  }
}

resource "aws_instance" "cloudforge_ec2" {
  ami           = data.aws_ami.amazon_linux.id
  instance_type = var.instance_type

  source_dest_check = false

  subnet_id              = aws_subnet.cloudforge_public_subnet.id
  vpc_security_group_ids = [aws_security_group.cloudforge_sg.id]

  key_name             = aws_key_pair.cloudforge_key.key_name
  iam_instance_profile = aws_iam_instance_profile.cloudforge_ec2_profile.name

  tags = {
    Name = "${var.project_name}-ec2"
  }
}

resource "aws_iam_role" "cloudforge_ec2_role" {
  name = "${var.project_name}-ec2-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Principal = {
        Service = "ec2.amazonaws.com"
      }

      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "cloudforge_ecr_read" {
  role       = aws_iam_role.cloudforge_ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

resource "aws_iam_instance_profile" "cloudforge_ec2_profile" {
  name = "${var.project_name}-ec2-profile"
  role = aws_iam_role.cloudforge_ec2_role.name
}

resource "aws_key_pair" "cloudforge_key" {
  key_name   = "${var.project_name}-key"
  public_key = file("~/.ssh/cloudforge.pub")

  tags = {
    Name = "${var.project_name}-key"
  }
}
