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

output "bastion_public_ip" {
  description = "Adresse IP publique du bastion"
  value       = aws_instance.bastion.public_ip
}

output "site_public_ip" {
  description = "Adresse IP publique du site (pare-feu)"
  value       = aws_eip.firewall.public_ip
}

output "rds_endpoint" {
  description = "Adresse privee de la base"
  value       = aws_db_instance.postgres.address
}

output "s3_bucket" {
  description = "Nom du bucket S3"
  value       = aws_s3_bucket.assets.bucket
}

output "web_private_ips" {
  description = "Adresses privees des serveurs web"
  value       = sort(data.aws_instances.web.private_ips)
}

output "soc_private_ips" {
  description = "Adresses privees de Wazuh et Shuffle"
  value       = { for nom, vm in aws_instance.soc : nom => vm.private_ip }
}
