output "vpc_id" {
  description = "Identifiant du VPC"
  value       = aws_vpc.main.id
}

output "subnets" {
  description = "Nom, identifiant et plage de chaque subnet"
  value       = { for nom, s in aws_subnet.this : nom => { id = s.id, cidr = s.cidr_block } }
}

output "nat_public_ip" {
  description = "Adresse IP publique du NAT Gateway"
  value       = aws_eip.nat.public_ip
}
