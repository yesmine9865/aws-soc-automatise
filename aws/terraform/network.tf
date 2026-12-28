# Plan d'adressage : 3 niveaux x 2 zones = 6 subnets
locals {
  subnets = {
    public-a = { num = 1, az = "a", tier = "public" }
    public-b = { num = 5, az = "b", tier = "public" }
    app-a    = { num = 2, az = "a", tier = "app" }
    app-b    = { num = 6, az = "b", tier = "app" }
    db-a     = { num = 3, az = "a", tier = "db" }
    db-b     = { num = 4, az = "b", tier = "db" }
  }
}

# Le reseau prive
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "${var.project}-vpc" }
}

# Les 6 subnets, crees en boucle
resource "aws_subnet" "this" {
  for_each = local.subnets

  vpc_id                  = aws_vpc.main.id
  cidr_block              = cidrsubnet(var.vpc_cidr, 8, each.value.num)
  availability_zone       = "${var.region}${each.value.az}"
  map_public_ip_on_launch = false

  tags = { Name = "${var.project}-subnet-${each.key}" }
}

# Porte d'entree et de sortie Internet du VPC
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id

  tags = { Name = "${var.project}-igw" }
}

# NAT Gateway : sortie Internet pour les subnets app
resource "aws_eip" "nat" {
  domain = "vpc"

  tags = { Name = "${var.project}-eip-nat" }
}

resource "aws_nat_gateway" "nat" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.this["public-a"].id
  depends_on    = [aws_internet_gateway.igw]

  tags = { Name = "${var.project}-nat" }
}

# Table publique : Internet via l'Internet Gateway
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = { Name = "${var.project}-rt-public" }
}

# Table app : Internet en sortie seulement, via le NAT
resource "aws_route_table" "app" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat.id
  }

  tags = { Name = "${var.project}-rt-app" }
}

# Table db : aucune route Internet
resource "aws_route_table" "db" {
  vpc_id = aws_vpc.main.id

  tags = { Name = "${var.project}-rt-db" }
}

# Chaque subnet est relie a la table de son niveau
locals {
  route_tables = {
    public = aws_route_table.public.id
    app    = aws_route_table.app.id
    db     = aws_route_table.db.id
  }
}

resource "aws_route_table_association" "this" {
  for_each = local.subnets

  subnet_id      = aws_subnet.this[each.key].id
  route_table_id = local.route_tables[each.value.tier]
}
