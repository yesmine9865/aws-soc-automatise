# Derniere image Ubuntu 24.04 publiee par Canonical
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

# Cle SSH publique envoyee a AWS
resource "aws_key_pair" "lab" {
  key_name   = "${var.project}-key"
  public_key = file(pathexpand(var.ssh_public_key))
}

# Bastion : seul point d'entree SSH
resource "aws_instance" "bastion" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t3.micro"
  subnet_id                   = aws_subnet.this["public-a"].id
  associate_public_ip_address = true
  vpc_security_group_ids      = [aws_security_group.bastion.id]
  key_name                    = aws_key_pair.lab.key_name

  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 8
    encrypted   = true
  }

  lifecycle {
    ignore_changes = [ami]
  }

  tags = { Name = "${var.project}-bastion" }
}

# Pare-feu : interface WAN, cote Internet
resource "aws_network_interface" "fw_wan" {
  subnet_id         = aws_subnet.this["public-a"].id
  private_ips       = [cidrhost(aws_subnet.this["public-a"].cidr_block, 10)]
  security_groups   = [aws_security_group.firewall.id]
  source_dest_check = false

  tags = { Name = "${var.project}-fw-wan" }
}

# Pare-feu : interface LAN, cote serveurs web
resource "aws_network_interface" "fw_lan" {
  subnet_id         = aws_subnet.this["app-a"].id
  private_ips       = [cidrhost(aws_subnet.this["app-a"].cidr_block, 10)]
  security_groups   = [aws_security_group.firewall.id]
  source_dest_check = false

  tags = { Name = "${var.project}-fw-lan" }
}

# VM Linux nftables, en remplacement du FortiGate
resource "aws_instance" "firewall" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = "t3.small"
  key_name      = aws_key_pair.lab.key_name

  network_interface {
    device_index         = 0
    network_interface_id = aws_network_interface.fw_wan.id
  }

  network_interface {
    device_index         = 1
    network_interface_id = aws_network_interface.fw_lan.id
  }

  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 8
    encrypted   = true
  }

  lifecycle {
    ignore_changes = [ami]
  }

  tags = { Name = "${var.project}-firewall" }
}

# Adresse publique fixe du site
resource "aws_eip" "firewall" {
  domain            = "vpc"
  network_interface = aws_network_interface.fw_wan.id
  depends_on        = [aws_internet_gateway.igw, aws_instance.firewall]

  tags = { Name = "${var.project}-eip-firewall" }
}
