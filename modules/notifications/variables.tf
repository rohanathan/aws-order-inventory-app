variable "project" {
  description = "Project name prefix"
  type        = string
}

variable "region" {
  description = "AWS region"
  type        = string
}

variable "alert_email" {
  description = "Email address to receive low stock alerts"
  type        = string
}

variable "invoice_sender_email" {
  description = "SES-verified email used as the sender for invoice emails"
  type        = string
}

variable "reportlab_layer_arn" {
  description = "Optional Lambda Layer ARN that contains the reportlab library"
  type        = string
  default     = ""
}
