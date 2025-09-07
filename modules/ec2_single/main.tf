locals {
  user_data = templatefile("${path.module}/userdata.tftpl", {
    app_port = var.app_port
    orders_table    = var.orders_table_name
    inventory_table = var.inventory_table_name
    aws_region      = var.aws_region
    low_stock_queue_url = var.low_stock_queue_url
    invoice_queue_url   = var.invoice_queue_url
  })
}

data "aws_caller_identity" "current" {}

locals {
  orders_arn = "arn:aws:dynamodb:${var.aws_region}:${data.aws_caller_identity.current.account_id}:table/${var.orders_table_name}"
  inventory_arn = "arn:aws:dynamodb:${var.aws_region}:${data.aws_caller_identity.current.account_id}:table/${var.inventory_table_name}"
}

data "aws_ami" "al2023" {
  owners      = ["137112412989"] # Amazon Linux
  most_recent = true
  filter { 
    name = "name" 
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

resource "aws_iam_role" "role" {
  name               = "${var.name}-ec2-role"
  assume_role_policy = data.aws_iam_policy_document.assume_ec2.json
  tags               = var.tags
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "profile" {
  name = "${var.name}-instance-profile"
  role = aws_iam_role.role.name
}

data "aws_iam_policy_document" "ddb" {
  statement {
    actions = [
      "dynamodb:DescribeTable",
      "dynamodb:GetItem",
      "dynamodb:PutItem",
      "dynamodb:UpdateItem",
      "dynamodb:Query",
      "dynamodb:Scan",
      "dynamodb:TransactWriteItems"
    ]

    resources = [
      "arn:aws:dynamodb:${var.aws_region}:${data.aws_caller_identity.current.account_id}:table/${var.orders_table_name}",
      "arn:aws:dynamodb:${var.aws_region}:${data.aws_caller_identity.current.account_id}:table/${var.inventory_table_name}"
    ]
  }
}

resource "aws_iam_policy" "ddb" {
  name   = "${var.name}-ddb-policy"
  policy = data.aws_iam_policy_document.ddb.json
}

resource "aws_iam_role_policy_attachment" "ddb" {
  role       = aws_iam_role.role.name
  policy_arn = aws_iam_policy.ddb.arn
}

data "aws_iam_policy_document" "sqs_send" {
  statement {
    actions = [
      "sqs:SendMessage",
      "sqs:SendMessageBatch"
    ]
    resources = compact([
      var.low_stock_queue_arn,
      var.invoice_queue_arn,
    ])
  }
}

resource "aws_iam_policy" "sqs_send" {
  name   = "${var.name}-sqs-send-policy"
  policy = data.aws_iam_policy_document.sqs_send.json
}

resource "aws_iam_role_policy_attachment" "sqs_send" {
  role       = aws_iam_role.role.name
  policy_arn = aws_iam_policy.sqs_send.arn
}


resource "aws_instance" "this" {
  ami                         = data.aws_ami.al2023.id
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = [var.backend_sg_id]
  iam_instance_profile        = aws_iam_instance_profile.profile.name
  key_name                    = var.key_name          # stays null unless you set it
  associate_public_ip_address = false

  user_data = local.user_data
  user_data_replace_on_change = true

  tags = merge(var.tags, { Name = "${var.name}-ec2-single" })
}

resource "aws_lb_target_group_attachment" "attach" {
  target_group_arn = var.tg_arn
  target_id        = aws_instance.this.id
  port             = var.app_port
}
