variable "frontend_bucket_name" {
  description = "Name of the S3 bucket for hosting frontend"
  type        = string
}

variable "alb_dns_name" {
  description = "DNS name of the ALB for API origin"
  type        = string
}