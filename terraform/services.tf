locals {
  backend_services = toset(["status", "deployment"])
}

data "aws_caller_identity" "current" {}

resource "aws_subnet" "cloudforge_private_subnet" {
  vpc_id                  = aws_vpc.cloudforge_vpc.id
  availability_zone       = aws_subnet.cloudforge_public_subnet.availability_zone
  cidr_block              = var.private_subnet_cidr
  map_public_ip_on_launch = false

  tags = {
    Name = "${var.project_name}-private-subnet"
  }
}

resource "aws_route_table" "cloudforge_private_rt" {
  vpc_id = aws_vpc.cloudforge_vpc.id

  route {
    cidr_block           = "0.0.0.0/0"
    network_interface_id = aws_instance.cloudforge_ec2.primary_network_interface_id
  }

  tags = {
    Name = "${var.project_name}-private-rt"
  }
}

resource "aws_route_table_association" "cloudforge_private" {
  subnet_id      = aws_subnet.cloudforge_private_subnet.id
  route_table_id = aws_route_table.cloudforge_private_rt.id
}

resource "aws_security_group" "cloudforge_backend" {
  name        = "${var.project_name}-backend-sg"
  description = "API and SSH access from the CloudForge frontend EC2"
  vpc_id      = aws_vpc.cloudforge_vpc.id

  dynamic "ingress" {
    for_each = toset([22, 8080])
    content {
      from_port       = ingress.value
      to_port         = ingress.value
      protocol        = "tcp"
      security_groups = [aws_security_group.cloudforge_sg.id]
    }
  }

  dynamic "egress" {
    for_each = toset([80, 443])
    content {
      from_port   = egress.value
      to_port     = egress.value
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  }
}

resource "aws_instance" "cloudforge_backend" {
  for_each = local.backend_services

  ami                         = data.aws_ami.amazon_linux.id
  instance_type               = var.backend_instance_type
  subnet_id                   = aws_subnet.cloudforge_private_subnet.id
  associate_public_ip_address = false
  vpc_security_group_ids      = [aws_security_group.cloudforge_backend.id]
  key_name                    = aws_key_pair.cloudforge_key.key_name
  iam_instance_profile        = aws_iam_instance_profile.cloudforge_ec2_profile.name

  credit_specification {
    cpu_credits = "standard"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 8
    encrypted   = true
  }

  metadata_options {
    http_tokens = "required"
  }

  tags = {
    Name = "${var.project_name}-${each.key}"
  }
}

resource "aws_ecr_repository" "cloudforge_backend" {
  for_each = local.backend_services
  name     = "${var.project_name}-${each.key}"
}

resource "aws_ecr_lifecycle_policy" "cloudforge_backend" {
  for_each   = aws_ecr_repository.cloudforge_backend
  repository = each.value.name

  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "Retain the five most recent images"
      selection = {
        tagStatus   = "any"
        countType   = "imageCountMoreThan"
        countNumber = 5
      }
      action = { type = "expire" }
    }]
  })
}

resource "aws_iam_role_policy" "github_backend_ecr_push" {
  name = "${var.project_name}-backend-ecr-push"
  role = var.github_ecr_role_name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "ecr:BatchCheckLayerAvailability",
        "ecr:BatchGetImage",
        "ecr:CompleteLayerUpload",
        "ecr:InitiateLayerUpload",
        "ecr:PutImage",
        "ecr:UploadLayerPart",
      ]
      Resource = [for repository in aws_ecr_repository.cloudforge_backend : repository.arn]
    }]
  })
}
