output "orders_table_name"    { value = aws_dynamodb_table.orders.id }
output "inventory_table_name" { value = aws_dynamodb_table.inventory.id }
output "inventory_stream_arn" { value = aws_dynamodb_table.inventory.stream_arn }

output "orders_table_arn"     { value = aws_dynamodb_table.orders.arn }
output "inventory_table_arn"  { value = aws_dynamodb_table.inventory.arn }
