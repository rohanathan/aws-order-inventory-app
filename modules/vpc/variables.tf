variable "name" { 
  type = string 
}

variable "vpc_cidr" { 
  type = string 
}

variable "azs" { 
  type = list(string) 
} # e.g. ["eu-west-2a","eu-west-2b"]

variable "public_subnet_cidrs" {
  type = list(string)
}

variable "private_app_subnet_cidrs" {
  type = list(string)
}

variable "private_data_subnet_cidrs" {
  type = list(string)
}

variable "enable_nat_gateway" {
  type    = bool
  default = false
}

variable "enable_interface_endpoints" {
  type    = bool
  default = false
}

variable "tags" {
  type    = map(string)
  default = {}
}
