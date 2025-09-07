variable "orders_table_name"    { type = string }
variable "inventory_table_name" { type = string }
variable "tags"                 { 
    type = map(string) 
    default = {} 
    }
