locals {
  user_data = <<-EOF
    #!/bin/bash
    set -eux

    # System update + Python
    dnf -y update
    dnf -y install python3 python3-pip

    # App files
    mkdir -p /opt/app
    cat >/opt/app/main.py <<'PY'
from fastapi import FastAPI
app = FastAPI()

@app.get("/healthz")
def healthz():
    return {"ok": True}

@app.get("/")
def root():
    return {"service": "aws-mvp-backend", "status": "running"}
PY

    # Install runtime
    pip3 install --upgrade pip
    pip3 install fastapi uvicorn

    # Systemd service
    cat >/etc/systemd/system/mvp.service <<'UNIT'
[Unit]
Description=AWS MVP FastAPI
After=network.target

[Service]
User=root
WorkingDirectory=/opt/app
ExecStart=/usr/bin/python3 -m uvicorn main:app --host 0.0.0.0 --port ${var.app_port}
Restart=always
Environment=PYTHONUNBUFFERED=1

[Install]
WantedBy=multi-user.target
UNIT

    systemctl daemon-reload
    systemctl enable mvp.service
    systemctl start mvp.service
  EOF
}

data "aws_ami" "al2023" {
  owners      = ["137112412989"] # Amazon Linux
  most_recent = true
  filter {
    name   = "name"
    values = ["al2023-ami-*-kernel-6.1-x86_64"]
  }
}

# Instance role for SSM
data "aws_iam_policy_document" "assume_ec2" {
  statement {
    actions = ["sts:AssumeRole"]
    principals { 
        type = "Service"
        identifiers = ["ec2.amazonaws.com"] 
        }
  }
}

resource "aws_iam_role" "ec2_role" {
  name               = "${var.name}-ec2-role"
  assume_role_policy = data.aws_iam_policy_document.assume_ec2.json
  tags               = var.tags
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "this" {
  name = "${var.name}-instance-profile"
  role = aws_iam_role.ec2_role.name
}

resource "aws_launch_template" "this" {
  name_prefix   = "${var.name}-lt-"
  image_id      = data.aws_ami.al2023.id
  instance_type = var.instance_type
  key_name      = var.key_name # null means omit

  iam_instance_profile { name = aws_iam_instance_profile.this.name }

  vpc_security_group_ids = [var.backend_sg_id]

  user_data = local.user_data

  tag_specifications {
    resource_type = "instance"
    tags = merge(var.tags, { Name = "${var.name}-ec2" })
  }
}

resource "aws_autoscaling_group" "this" {
  name                      = "${var.name}-asg"
  max_size                  = var.max_size
  min_size                  = var.min_size
  desired_capacity          = var.desired
  vpc_zone_identifier       = var.privapp_subnet_ids
  health_check_type         = "ELB"
  health_check_grace_period = 300

  launch_template {
    id      = aws_launch_template.this.id
    version = "$Latest"
  }

  target_group_arns = [var.tg_arn]

  tag {
    key                 = "Name"
    value               = "${var.name}-ec2"
    propagate_at_launch = true
  }
  lifecycle {
    create_before_destroy = true
  }
}
