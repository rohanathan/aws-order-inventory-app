resource "aws_dynamodb_table" "orders" {
  name         = var.orders_table_name
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "orderId"

  attribute { 
    name = "orderId"
   type = "S" 
   }

  tags = merge(var.tags, { Name = var.orders_table_name })
}

resource "aws_dynamodb_table" "inventory" {
  name         = var.inventory_table_name
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "sku"

  attribute { 
    name = "sku"
  type = "S" 
  }

  # stream for low-stock lambda later
  stream_enabled   = true
  stream_view_type = "NEW_AND_OLD_IMAGES"

  tags = merge(var.tags, { Name = var.inventory_table_name })
}
