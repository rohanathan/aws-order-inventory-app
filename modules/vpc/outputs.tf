output "vpc_id"             { value = aws_vpc.this.id }
output "public_subnet_ids"  { value = values(aws_subnet.public)[*].id }
output "privapp_subnet_ids" { value = values(aws_subnet.private_app)[*].id }
output "privdata_subnet_ids"{ value = values(aws_subnet.private_data)[*].id }

# NAT Gateway Outputs
output "nat_gateway_id" {
  value       = try(aws_nat_gateway.nat[0].id, null)
  description = "The ID of the NAT Gateway "
}

output "nat_public_ip" {
  value       = try(aws_eip.nat[0].public_ip, null)
  description = "The public IP address of the NAT Gateway"
}