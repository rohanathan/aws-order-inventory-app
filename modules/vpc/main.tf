resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true
  tags                 = merge(var.tags, { Name = "${var.name}-vpc" })
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.name}-igw" })
}

# Subnets
resource "aws_subnet" "public" {
  for_each                = toset([for i, cidr in var.public_subnet_cidrs : "${i}:${cidr}"])
  vpc_id                  = aws_vpc.this.id
  cidr_block              = split(":", each.value)[1]
  availability_zone       = var.azs[tonumber(split(":", each.key)[0])]
  map_public_ip_on_launch = true
  tags                    = merge(var.tags, { Name = "${var.name}-public-${each.key}" })
}

resource "aws_subnet" "private_app" {
  for_each          = toset([for i, cidr in var.private_app_subnet_cidrs : "${i}:${cidr}"])
  vpc_id            = aws_vpc.this.id
  cidr_block        = split(":", each.value)[1]
  availability_zone = var.azs[tonumber(split(":", each.key)[0])]
  tags              = merge(var.tags, { Name = "${var.name}-privapp-${each.key}" })
}

resource "aws_subnet" "private_data" {
  for_each          = toset([for i, cidr in var.private_data_subnet_cidrs : "${i}:${cidr}"])
  vpc_id            = aws_vpc.this.id
  cidr_block        = split(":", each.value)[1]
  availability_zone = var.azs[tonumber(split(":", each.key)[0])]
  tags              = merge(var.tags, { Name = "${var.name}-privdata-${each.key}" })
}

# Route tables
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.name}-rt-public" })
}

resource "aws_route" "public_default" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.igw.id
}

resource "aws_route_table_association" "public_assoc" {
  for_each       = aws_subnet.public
  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

# NAT (optional)
resource "aws_eip" "nat" {
  count      = var.enable_nat_gateway ? 1 : 0
  domain     = "vpc"
  depends_on = [aws_internet_gateway.igw]
  tags       = merge(var.tags, { Name = "${var.name}-nat-eip" })
}

resource "aws_nat_gateway" "nat" {
  count         = var.enable_nat_gateway ? 1 : 0
  allocation_id = aws_eip.nat[0].id
  subnet_id     = element(values(aws_subnet.public)[*].id, 0)
  tags          = merge(var.tags, { Name = "${var.name}-nat" })
}

resource "aws_route_table" "private_app" {
  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.name}-rt-privapp" })
}

resource "aws_route_table_association" "privapp_assoc" {
  for_each       = aws_subnet.private_app
  subnet_id      = each.value.id
  route_table_id = aws_route_table.private_app.id
}

resource "aws_route" "privapp_default_via_nat" {
  count                  = var.enable_nat_gateway ? 1 : 0
  route_table_id         = aws_route_table.private_app.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.nat[0].id
}

resource "aws_route_table" "private_data" {
  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.name}-rt-privdata" })
}

resource "aws_route_table_association" "privdata_assoc" {
  for_each       = aws_subnet.private_data
  subnet_id      = each.value.id
  route_table_id = aws_route_table.private_data.id
}

# Free endpoints: S3 + DynamoDB (Gateway)
resource "aws_vpc_endpoint" "s3" {
  vpc_id            = aws_vpc.this.id
  service_name      = "com.amazonaws.${data.aws_region.current.id}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.private_app.id, aws_route_table.private_data.id]
  tags              = merge(var.tags, { Name = "${var.name}-vpce-s3" })
}

resource "aws_vpc_endpoint" "dynamodb" {
  vpc_id            = aws_vpc.this.id
  service_name      = "com.amazonaws.${data.aws_region.current.id}.dynamodb"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.private_app.id, aws_route_table.private_data.id]
  tags              = merge(var.tags, { Name = "${var.name}-vpce-dynamodb" })
}

# Optional Interface endpoints (kept OFF for free-tier)
locals {
  interface_services = [
    "sqs", "secretsmanager", "logs", "ecr.api", "ecr.dkr", "sts",
    "ssm", "ssmmessages", "ec2messages"
  ]
}

data "aws_region" "current" {}

resource "aws_vpc_endpoint" "interface" {
  for_each          = var.enable_interface_endpoints ? toset(local.interface_services) : toset([])
  vpc_id            = aws_vpc.this.id
  service_name      = "com.amazonaws.${data.aws_region.current.id}.${each.value}"
  vpc_endpoint_type = "Interface"
  subnet_ids        = values(aws_subnet.private_app)[*].id
  security_group_ids = [
    aws_default_security_group.this.id
  ]
  private_dns_enabled = true
  tags                = merge(var.tags, { Name = "${var.name}-vpce-${each.value}" })
}

resource "aws_default_security_group" "this" {
  vpc_id = aws_vpc.this.id

  ingress {
    protocol  = "-1"
    from_port = 0
    to_port   = 0
    self      = true
  }

  egress {
    protocol    = "-1"
    from_port   = 0
    to_port     = 0
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, { Name = "${var.name}-default-sg" })
}
