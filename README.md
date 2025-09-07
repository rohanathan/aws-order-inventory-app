AWS MVP: Order & Inventory App

Fast, minimal demo of an Orders + Inventory backend on AWS with a simple frontend. It shows API + DynamoDB, SQS-driven notifications, PDF invoice generation to S3, and SES email.

Overview
- Backend: FastAPI (Uvicorn) on Amazon Linux EC2 behind an ALB
- Data: DynamoDB tables (orders, inventory)
- Async: SQS queues (low-stock-queue, invoice-queue)
- Notifications:
  - Lambda low-stock processor → SNS email
  - Lambda invoice processor → generates PDF with ReportLab, uploads to S3, emails link via SES
- Frontend: Static site in S3 with CloudFront

Repo Layout
- aws-mvp/envs/dev/: Environment wiring for dev
- aws-mvp/modules/: Reusable Terraform modules (vpc, alb, sg, ec2_single, dynamodb, notifications, s3_cloudfront)
- aws-mvp/modules/ec2_single/userdata.tftpl: Bootstraps FastAPI app and systemd service
- aws-mvp/modules/notifications/lambda_*: Lambda sources for low stock + invoice

Prerequisites
- Terraform >= 1.4, AWS CLI configured for target account/region
- SES in sandbox is fine (verify both sender and recipient in the same region)
- A Lambda Layer with ReportLab for Python 3.12 (instructions below)

Quick Start (Dev)
1) Build + publish ReportLab layer (Linux-compatible)
- With Docker:
  docker run --rm -it -v "$PWD:/opt" -w /opt public.ecr.aws/lambda/python:3.12 bash
  mkdir -p layer/python/lib/python3.12/site-packages
  pip install --no-cache-dir -t layer/python/lib/python3.12/site-packages reportlab
  cd layer && zip -r ../reportlab-py312.zip python
  exit
  aws lambda publish-layer-version --layer-name reportlab-layer --zip-file fileb://reportlab-py312.zip --compatible-runtimes python3.12 --region eu-west-2
- Note the LayerVersionArn (e.g., arn:aws:lambda:eu-west-2:...:layer:reportlab-layer:2).

2) Deploy infrastructure
  cd aws-mvp/envs/dev
  terraform init
  terraform apply -var="reportlab_layer_arn=<YOUR_LAYER_ARN>"
Key outputs: alb_dns, invoice_queue_url, low_stock_queue_url, s3_bucket_name (invoices), etc.

Using The App
- Health check:
  curl -sf http://<alb_dns>/healthz
- Seed inventory item:
  PUT http://<alb_dns>/inventory/sku-123
  {
    "name": "Demo Item",
    "stock": 10,
    "price": 19.99
  }
- Place an order (triggers SQS → Lambda → S3 invoice → SES email):
  POST http://<alb_dns>/orders
  {
    "sku": "sku-123",
    "quantity": 1,
    "customerEmail": "<verified-recipient@yourmail>",
    "customerName": "Demo User"
  }
- SES sandbox: verify both sender and recipient in the same region (eu-west-2) or use the SES simulator success@simulator.amazonses.com.

Invoice Flow
1) FastAPI creates order and decrements inventory using DynamoDB TransactWrite
2) FastAPI sends message to invoice-queue (SQS)
3) Lambda ...-invoice-processor consumes SQS, generates a PDF with ReportLab, uploads to S3 (<project>-invoices/invoices/{orderId}.pdf), and emails a presigned link via SES
4) Low-stock path: Lambda ...-low-stock-processor sends SNS email when inventory drops low

Troubleshooting
- EC2 app
  - Logs: journalctl -u mvp -n 200 --no-pager
  - Health: curl -v http://<alb_dns>/healthz
- Lambda
  - CloudWatch Logs for ...-invoice-processor and ...-low-stock-processor
  - Common issues: missing Linux-compatible ReportLab layer; SES sandbox/verification
- SES
  - Check sandbox status, sender/recipient verification, and suppression list
- SQS
  - “In-flight” messages indicate Lambda is retrying; see Lambda logs for root cause

Configuration Notes
- App port: set in Terraform (app_port, defaults to 8080); user-data renders it directly into the systemd ExecStart
- SES emails: set sender address via Terraform (invoice_sender_email) and verify it in SES
- Region: samples assume eu-west-2

Cleanup
  cd aws-mvp/envs/dev
  terraform destroy
