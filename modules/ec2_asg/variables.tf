variable "name"                { type = string }
variable "backend_sg_id"       { type = string }
variable "privapp_subnet_ids"  { type = list(string) }
variable "tg_arn"              { type = string }

variable "instance_type" { 
    type = string  
    default = "t2.micro" 
    }
variable "app_port"      {
     type = number  
     default = 8080 
     }
variable "desired"       { 
    type = number  
    default = 2 
    }
variable "min_size"      { 
    type = number  
    default = 2 
    }
variable "max_size"      { 
    type = number  
    default = 2 
    }
variable "key_name"      { 
    type = string  
    default = null 
    } # optional SSH key; SSM preferred
variable "tags"          {
     type = map(string) 
     default = {} 
     }
