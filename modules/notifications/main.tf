terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = ">= 2.4.0"
    }
  }
}

# SQS Queues
resource "aws_sqs_queue" "low_stock" {
  name                       = "low-stock-queue"
  visibility_timeout_seconds = 300
}

resource "aws_sqs_queue" "invoice" {
  name                       = "invoice-queue"
  visibility_timeout_seconds = 300
}

# SNS Topic + Subscription
resource "aws_sns_topic" "low_stock" {
  name = "low-stock-alerts"
}

resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.low_stock.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# S3 Bucket for Invoices
resource "aws_s3_bucket" "invoices" {
  bucket = "${var.project}-invoices"
}

resource "aws_s3_bucket_public_access_block" "invoices" {
  bucket                  = aws_s3_bucket.invoices.id
  block_public_acls       = true
  ignore_public_acls      = true
  block_public_policy     = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "invoices" {
  bucket = aws_s3_bucket.invoices.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# IAM Role for Lambdas
data "aws_iam_policy_document" "assume_lambda" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "lambda" {
  name               = "${var.project}-notifications-lambda-role"
  assume_role_policy = data.aws_iam_policy_document.assume_lambda.json
}

resource "aws_iam_role_policy_attachment" "basic" {
  role       = aws_iam_role.lambda.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_iam_role_policy_attachment" "sqs" {
  role       = aws_iam_role.lambda.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSQSFullAccess"
}

resource "aws_iam_role_policy_attachment" "sns" {
  role       = aws_iam_role.lambda.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSNSFullAccess"
}

resource "aws_iam_role_policy_attachment" "ses" {
  role       = aws_iam_role.lambda.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSESFullAccess"
}

resource "aws_iam_role_policy_attachment" "s3" {
  role       = aws_iam_role.lambda.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonS3FullAccess"
}


# Package Lambda code
data "archive_file" "low_stock" {
  type        = "zip"
  source_dir  = "${path.module}/lambda_low_stock"
  output_path = "${path.module}/lambda_low_stock.zip"
}

data "archive_file" "invoice" {
  type        = "zip"
  source_dir  = "${path.module}/lambda_invoice"
  output_path = "${path.module}/lambda_invoice.zip"
}

# Lambda Functions
resource "aws_lambda_function" "low_stock" {
  function_name = "${var.project}-low-stock-processor"
  role          = aws_iam_role.lambda.arn
  runtime       = "python3.12"
  handler       = "lambda_function.lambda_handler"
  filename      = data.archive_file.low_stock.output_path
  source_code_hash = data.archive_file.low_stock.output_base64sha256
  timeout       = 30

  environment {
    variables = {
      SNS_TOPIC_ARN = aws_sns_topic.low_stock.arn
    }
  }
}

resource "aws_lambda_function" "invoice" {
  function_name = "${var.project}-invoice-processor"
  role          = aws_iam_role.lambda.arn
  runtime       = "python3.12"
  handler       = "lambda_function.lambda_handler"
  filename      = data.archive_file.invoice.output_path
  source_code_hash = data.archive_file.invoice.output_base64sha256
  timeout       = 60

  environment {
    variables = {
      INVOICE_BUCKET        = aws_s3_bucket.invoices.bucket
      INVOICE_SENDER_EMAIL  = var.invoice_sender_email
    }
  }
  layers = var.reportlab_layer_arn == "" ? null : [var.reportlab_layer_arn]
}

# Event Source Mappings (SQS to Lambda)
resource "aws_lambda_event_source_mapping" "low_stock" {
  event_source_arn = aws_sqs_queue.low_stock.arn
  function_name    = aws_lambda_function.low_stock.arn
  batch_size       = 10
  enabled          = true
}

resource "aws_lambda_event_source_mapping" "invoice" {
  event_source_arn = aws_sqs_queue.invoice.arn
  function_name    = aws_lambda_function.invoice.arn
  batch_size       = 5
  enabled          = true
}
