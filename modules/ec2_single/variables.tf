variable "name"             { type = string }
variable "subnet_id"        { type = string }              # one private-app subnet
variable "backend_sg_id"    { type = string }
variable "tg_arn"           { type = string }
variable "instance_type"    { 
    type = string  
    default = "t2.micro" 
    }
variable "app_port"         { 
    type = number  
    default = 8080 
    }
variable "key_name"         { 
    type = string  
    default = null 
    }
variable "tags"             { 
    type = map(string) 
    default = {} 
    }
variable "orders_table_name"    {
     type = string
     default = null 
     }
variable "inventory_table_name" { 
    type = string
    default = null 
    }
variable "aws_region"           {
     type = string 
     }

variable "low_stock_queue_url" {
  type    = string
  default = null
}

variable "invoice_queue_url" {
  type    = string
  default = null
}

variable "low_stock_queue_arn" {
  type    = string
  default = null
}

variable "invoice_queue_arn" {
  type    = string
  default = null
}
