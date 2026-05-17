provider "aws" {
  region  = var.aws_region
  profile = "AdminAccess-565428532910"
}

# Option A: Official RHEL 9 from AWS (has ~$0.06/hr software charge)
data "aws_ami" "rhel9" {
  count       = var.use_rhel ? 1 : 0
  most_recent = true
  owners      = ["309956199498"] # Red Hat's official AWS account

  filter {
    name   = "name"
    values = ["RHEL-9*x86_64*"]
  }
  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Option B: Amazon Linux 2023 (RPM/dnf-based, RHEL-compatible, FREE)
data "aws_ami" "al2023" {
  count       = var.use_rhel ? 0 : 1
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

locals {
  ami_id = var.use_rhel ? data.aws_ami.rhel9[0].id : data.aws_ami.al2023[0].id
}

# ── Networking ───────────────────────────────────────────────────────────────

data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

# ── Security Group ───────────────────────────────────────────────────────────

resource "aws_security_group" "cloudops_lab" {
  name        = "cloudops-lab-sg"
  description = "Allow SSH from your IP only"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    description = "SSH from my IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.your_ip_cidr]
  }

  ingress {
    description = "HTTP from anywhere"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTPS from anywhere"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name    = "cloudops-lab-sg"
    Purpose = "CloudOps Associate Study"
  }
}


# ── EC2 Instance ─────────────────────────────────────────────────────────────

resource "aws_key_pair" "handson" {
  key_name   = var.key_pair_name
  public_key = file("~/.ssh/id_rsa.pub")
}

resource "aws_iam_instance_profile" "cloudops_lab_profile" {
  name = "cloudops-lab-instance-profile"
  role = aws_iam_role.cloudops_lab_role.name
}

resource "aws_instance" "cloudops_lab" {
  ami                         = local.ami_id
  instance_type               = var.instance_type
  key_name                    = aws_key_pair.handson.key_name
  subnet_id                   = data.aws_subnets.default.ids[0]
  vpc_security_group_ids      = [aws_security_group.cloudops_lab.id]
  associate_public_ip_address = true
  user_data_replace_on_change = true
  iam_instance_profile        = aws_iam_instance_profile.cloudops_lab_profile.name
  monitoring                  = var.use_detailed_monitoring

  # Free Tier: 30 GB gp3 EBS
  root_block_device {
    volume_type           = "gp3"
    volume_size           = 20
    delete_on_termination = true
    encrypted             = true

    tags = {
      Name = "cloudops-lab-root"
    }
  }

  # Auto-stop after 8 hours to prevent accidental charges
  user_data = <<-EOF
    #cloud-config

    package_update: true
    package_upgrade: true

    packages:
      - nginx

    write_files:
      - path: /var/www/html/index.html
        permissions: '0644'
        content: |
          <body>
            <h1>Congratulations, you have successfully launched the Terraform EC2 sample.</h1>
          </body>

    runcmd:
      # Install SSM Agent only if missing
      - |
          if ! systemctl status amazon-ssm-agent >/dev/null 2>&1; then
            dnf install -y https://s3.${var.aws_region}.amazonaws.com/amazon-ssm-${var.aws_region}/latest/linux_amd64/amazon-ssm-agent.rpm
          fi

      # Enable/start SSM Agent
      - systemctl enable amazon-ssm-agent
      - systemctl start amazon-ssm-agent

      # Enable/start nginx
      - systemctl enable nginx
      - systemctl start nginx
  EOF

  tags = {
    Name    = "cloudops-lab"
    Purpose = "CloudOps Associate Study"
    Env     = "lab"
    Project = "CWAgentLab"
  }
}
