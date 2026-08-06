terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

# VPC e subnets em 2 AZs
resource "aws_vpc" "main" {
  cidr_block           = "10.1.0.0/16"
  enable_dns_hostnames = true

  tags = { Name = "lab-ha-vpc" }
}

resource "aws_subnet" "public_a" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.1.1.0/24"
  availability_zone       = "us-east-1a"
  map_public_ip_on_launch = true

  tags = { Name = "lab-subnet-public-a" }
}

resource "aws_subnet" "public_b" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.1.2.0/24"
  availability_zone       = "us-east-1b"
  map_public_ip_on_launch = true

  tags = { Name = "lab-subnet-public-b" }
}

resource "aws_internet_gateway" "gw" {
  vpc_id = aws_vpc.main.id
  tags   = { Name = "lab-ha-igw" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.gw.id
  }

  tags = { Name = "lab-ha-rt" }
}

resource "aws_route_table_association" "public_a" {
  subnet_id      = aws_subnet.public_a.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "public_b" {
  subnet_id      = aws_subnet.public_b.id
  route_table_id = aws_route_table.public.id
}

# Security Group
resource "aws_security_group" "allow_web" {
  name_prefix = "lab-ha-sg"
  vpc_id      = aws_vpc.main.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "lab-ha-sg" }
}

# Chave SSH
resource "tls_private_key" "deployer" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "aws_key_pair" "deployer" {
  key_name   = "lab-ha-key"
  public_key = tls_private_key.deployer.public_key_openssh
}

resource "local_file" "private_key" {
  content         = tls_private_key.deployer.private_key_pem
  filename        = "${path.module}/lab-ha-key.pem"
  file_permission = "0400"
}

# S3 Bucket
resource "aws_s3_bucket" "backups" {
  bucket_prefix = "lab-ha-backups-"
  force_destroy = true

  tags = { Name = "lab-ha-backups" }
}

# EC2 na AZ A
resource "aws_instance" "web_a" {
  ami                    = "ami-04b4f1a9cf54c11d0"
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.public_a.id
  vpc_security_group_ids = [aws_security_group.allow_web.id]
  key_name               = aws_key_pair.deployer.key_name
  user_data              = <<-EOF
              #!/bin/bash
              apt-get update
              apt-get install -y nginx
              echo "<h1>Server A - $(hostname)</h1>" > /var/www/html/index.html
              systemctl start nginx
              EOF

  root_block_device {
    volume_size = 8
    volume_type = "gp2"
  }

  tags = { Name = "lab-web-a" }
}

# EBS extra na EC2 A
resource "aws_ebs_volume" "extra_a" {
  availability_zone = "us-east-1a"
  size              = 5
  type              = "gp2"

  tags = { Name = "lab-ebs-extra-a" }
}

resource "aws_volume_attachment" "extra_a" {
  device_name = "/dev/sdh"
  volume_id   = aws_ebs_volume.extra_a.id
  instance_id = aws_instance.web_a.id
}

# EC2 na AZ B
resource "aws_instance" "web_b" {
  ami                    = "ami-04b4f1a9cf54c11d0"
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.public_b.id
  vpc_security_group_ids = [aws_security_group.allow_web.id]
  key_name               = aws_key_pair.deployer.key_name
  user_data              = <<-EOF
              #!/bin/bash
              apt-get update
              apt-get install -y nginx
              echo "<h1>Server B - $(hostname)</h1>" > /var/www/html/index.html
              systemctl start nginx
              EOF

  root_block_device {
    volume_size = 8
    volume_type = "gp2"
  }

  tags = { Name = "lab-web-b" }
}

# Application Load Balancer
resource "aws_lb" "main" {
  name               = "lab-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.allow_web.id]
  subnets            = [aws_subnet.public_a.id, aws_subnet.public_b.id]

  tags = { Name = "lab-alb" }
}

resource "aws_lb_target_group" "web" {
  name     = "lab-tg-web"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id

  health_check {
    path                = "/"
    healthy_threshold   = 2
    unhealthy_threshold = 2
    timeout             = 3
    interval            = 30
  }

  tags = { Name = "lab-tg-web" }
}

resource "aws_lb_target_group_attachment" "web_a" {
  target_group_arn = aws_lb_target_group.web.arn
  target_id        = aws_instance.web_a.id
  port             = 80
}

resource "aws_lb_target_group_attachment" "web_b" {
  target_group_arn = aws_lb_target_group.web.arn
  target_id        = aws_instance.web_b.id
  port             = 80
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.web.arn
  }
}
