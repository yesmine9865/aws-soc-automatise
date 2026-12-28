locals {
  # Les 2 machines du SOC
  soc_servers = {
    wazuh   = { type = var.wazuh_instance_type, disk = 50 }
    shuffle = { type = var.shuffle_instance_type, disk = 30 }
  }

  # Matrice des flux : qui (source) parle a qui (cible), sur quel port
  soc_flows = {
    evenements-web      = { cible = "wazuh", source = "web", port = 1514 }
    evenements-firewall = { cible = "wazuh", source = "firewall", port = 1514 }
    evenements-bastion  = { cible = "wazuh", source = "bastion", port = 1514 }
    inscription-web     = { cible = "wazuh", source = "web", port = 1515 }
    inscription-fw      = { cible = "wazuh", source = "firewall", port = 1515 }
    inscription-bastion = { cible = "wazuh", source = "bastion", port = 1515 }
    api-shuffle         = { cible = "wazuh", source = "shuffle", port = 55000 }
    dashboard-wazuh     = { cible = "wazuh", source = "bastion", port = 443 }
    ssh-wazuh           = { cible = "wazuh", source = "bastion", port = 22 }
    webhook             = { cible = "shuffle", source = "wazuh", port = 3001 }
    interface-shuffle   = { cible = "shuffle", source = "bastion", port = 3443 }
    ssh-shuffle         = { cible = "shuffle", source = "bastion", port = 22 }
  }

  soc_sources = {
    web      = aws_security_group.web.id
    firewall = aws_security_group.firewall.id
    bastion  = aws_security_group.bastion.id
    wazuh    = aws_security_group.soc["wazuh"].id
    shuffle  = aws_security_group.soc["shuffle"].id
  }
}

# Un Security Group par machine du SOC
resource "aws_security_group" "soc" {
  for_each = local.soc_servers

  name        = "${var.project}-sg-${each.key}"
  description = "SOC ${each.key}"
  vpc_id      = aws_vpc.main.id

  tags = { Name = "${var.project}-sg-${each.key}" }
}

# Une regle d'entree par ligne de la matrice
resource "aws_vpc_security_group_ingress_rule" "soc" {
  for_each = local.soc_flows

  security_group_id            = aws_security_group.soc[each.value.cible].id
  referenced_security_group_id = local.soc_sources[each.value.source]
  description                  = each.key
  ip_protocol                  = "tcp"
  from_port                    = each.value.port
  to_port                      = each.value.port
}

# Sortie autorisee : paquets, images Docker, notifications
resource "aws_vpc_security_group_egress_rule" "soc" {
  for_each = local.soc_servers

  security_group_id = aws_security_group.soc[each.key].id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

# Machines dans le subnet prive, sans adresse publique
resource "aws_instance" "soc" {
  for_each = var.soc_enabled ? local.soc_servers : {}

  ami                    = data.aws_ami.ubuntu.id
  instance_type          = each.value.type
  subnet_id              = aws_subnet.this["app-a"].id
  vpc_security_group_ids = [aws_security_group.soc[each.key].id]
  key_name               = aws_key_pair.lab.key_name

  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = each.value.disk
    encrypted   = true
  }

  lifecycle {
    ignore_changes = [ami]
  }

  tags = { Name = "${var.project}-${each.key}" }
}
