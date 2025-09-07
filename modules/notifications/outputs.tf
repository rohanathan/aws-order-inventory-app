output "invoice_queue_url" {
  value = aws_sqs_queue.invoice.id
}
output "invoice_queue_arn" {
  value = aws_sqs_queue.invoice.arn
}

output "low_stock_queue_url" {
  value = aws_sqs_queue.low_stock.id
}
output "low_stock_queue_arn" {
  value = aws_sqs_queue.low_stock.arn
}

output "lambda_invoice_name" {
  value = aws_lambda_function.invoice.function_name
}

output "lambda_low_stock_name" {
  value = aws_lambda_function.low_stock.function_name
}

output "sns_low_stock_topic_arn" {
  value = aws_sns_topic.low_stock.arn
}
