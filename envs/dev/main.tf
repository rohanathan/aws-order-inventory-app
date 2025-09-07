# Wires modules for the dev environment
# pull provider region from global/providers.tf var
locals {
  common_tags = {
    Project = "aws-mvp"
    Env     = "dev"
  }
}

module "vpc" {
  source   = "../../modules/vpc"
  name     = "aws-mvp-dev"
  vpc_cidr = "10.0.0.0/16"
  azs      = ["eu-west-2a", "eu-west-2b"]

  public_subnet_cidrs       = ["10.0.0.0/24", "10.0.1.0/24"]
  private_app_subnet_cidrs  = ["10.0.10.0/24", "10.0.11.0/24"]
  private_data_subnet_cidrs = ["10.0.20.0/24", "10.0.21.0/24"]

  enable_nat_gateway         = true  # free-tier mode
  enable_interface_endpoints = false # free-tier mode
  tags                       = local.common_tags
}

output "vpc_id" { value = module.vpc.vpc_id }
output "public_subnet_ids" { value = module.vpc.public_subnet_ids }
output "privapp_subnet_ids" { value = module.vpc.privapp_subnet_ids }
output "privdata_subnet_ids" { value = module.vpc.privdata_subnet_ids }
output "nat_gateway_id" {
  value = module.vpc.nat_gateway_id
}

output "nat_public_ip" {
  value = module.vpc.nat_public_ip
}

module "sg" {
  source   = "../../modules/sg"
  vpc_id   = module.vpc.vpc_id
  app_port = 8080
  tags     = { Project = "aws-mvp", Env = "dev" }
}

output "alb_sg_id" { value = module.sg.alb_sg_id }
output "backend_sg_id" { value = module.sg.backend_sg_id }


module "alb" {
  source            = "../../modules/alb"
  name              = "aws-mvp-dev-alb"
  vpc_id            = module.vpc.vpc_id
  public_subnet_ids = module.vpc.public_subnet_ids
  alb_sg_id         = module.sg.alb_sg_id
  target_port       = 8080
  health_check_path = "/healthz"
  tags              = { Project = "aws-mvp", Env = "dev" }
}

output "alb_dns" { value = module.alb.alb_dns_name }
output "tg_arn" { value = module.alb.tg_arn }


# module "ec2_asg" {
#   source             = "../../modules/ec2_asg"
#   name               = "aws-mvp-dev"
#   backend_sg_id      = module.sg.backend_sg_id
#   privapp_subnet_ids = module.vpc.privapp_subnet_ids
#   tg_arn             = module.alb.tg_arn

#   instance_type = "t2.micro"
#   app_port      = 8080
#   desired       = 0
#   min_size      = 0
#   max_size      = 0

#   tags = { Project = "aws-mvp", Env = "dev" }
# }

# output "asg_name" { value = module.ec2_asg.asg_name }
# output "lt_id" { value = module.ec2_asg.lt_id }

module "ec2_single" {
  source        = "../../modules/ec2_single"
  name          = "aws-mvp-dev"
  subnet_id     = module.vpc.privapp_subnet_ids[0]
  backend_sg_id = module.sg.backend_sg_id
  tg_arn        = module.alb.tg_arn

  instance_type = "t2.micro"
  app_port      = 8080

  # new:
  orders_table_name    = module.dynamodb.orders_table_name
  inventory_table_name = module.dynamodb.inventory_table_name
  aws_region           = "eu-west-2"

  # notifications integration
  low_stock_queue_url = module.notifications.low_stock_queue_url
  invoice_queue_url   = module.notifications.invoice_queue_url
  low_stock_queue_arn = module.notifications.low_stock_queue_arn
  invoice_queue_arn   = module.notifications.invoice_queue_arn

  tags = { Project = "aws-mvp", Env = "dev" }
}

output "ec2_single_id" { value = module.ec2_single.instance_id }

module "dynamodb" {
  source               = "../../modules/dynamodb"
  orders_table_name    = "orders-dev"
  inventory_table_name = "inventory-dev"
  tags                 = { Project = "aws-mvp", Env = "dev" }
}

# optional convenience outputs
output "orders_table" { value = module.dynamodb.orders_table_name }
output "inventory_table" { value = module.dynamodb.inventory_table_name }
output "inventory_stream" { value = module.dynamodb.inventory_stream_arn }



# ----------------------------
# Frontend (S3 + CloudFront)
# ----------------------------
module "s3_cloudfront" {
  source               = "../../modules/s3_cloudfront" # <- path to your s3 module
  frontend_bucket_name = "aws-mvp-frontend-090425-dev" # unique bucket name
  alb_dns_name         = module.alb.alb_dns_name
}


output "s3_bucket_name" {
  description = "Name of the S3 bucket"
  value       = module.s3_cloudfront.s3_bucket_name
}

output "s3_website_url" {
  description = "Website URL of the S3 bucket"
  value       = module.s3_cloudfront.s3_website_url
}

output "cloudfront_domain" {
  description = "Domain name of the CloudFront distribution"
  value       = module.s3_cloudfront.cloudfront_domain
}


module "notifications" {
  source               = "../../modules/notifications"
  project              = "aws-mvp-dev"
  region               = "eu-west-2"
  alert_email          = "rohanathan.s@hotmail.com"
  invoice_sender_email = "rohanathan.s@hotmail.com"
  reportlab_layer_arn  = var.reportlab_layer_arn
}

output "invoice_queue_url" {
  value = module.notifications.invoice_queue_url
}

output "low_stock_queue_url" {
  value = module.notifications.low_stock_queue_url
}

output "lambda_invoice_name" {
  value = module.notifications.lambda_invoice_name
}

output "lambda_low_stock_name" {
  value = module.notifications.lambda_low_stock_name
}

output "sns_low_stock_topic_arn" {
  value = module.notifications.sns_low_stock_topic_arn
}

# Supply the ReportLab layer ARN via -var or tfvars when available.
variable "reportlab_layer_arn" {
  description = "Lambda Layer ARN that provides reportlab for Python 3.12"
  type        = string
  default     = ""
}
