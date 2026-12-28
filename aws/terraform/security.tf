# Bastion : SSH depuis l'IP d'administration seulement
resource "aws_security_group" "bastion" {
  name        = "${var.project}-sg-bastion"
  description = "SSH depuis IP admin"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "SSH admin"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project}-sg-bastion" }
}

# Pare-feu : HTTP/HTTPS depuis Internet, SSH depuis le bastion
resource "aws_security_group" "firewall" {
  name        = "${var.project}-sg-firewall"
  description = "HTTP HTTPS Internet et SSH bastion"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTPS"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description     = "SSH bastion"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.bastion.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project}-sg-firewall" }
}

# Repartiteur interne : joignable par le pare-feu seulement
resource "aws_security_group" "lb" {
  name        = "${var.project}-sg-lb"
  description = "HTTP depuis le pare-feu"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "HTTP pare-feu"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.firewall.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = [var.vpc_cidr]
  }

  tags = { Name = "${var.project}-sg-lb" }
}

# Web : HTTP depuis le repartiteur, SSH depuis le bastion
resource "aws_security_group" "web" {
  name        = "${var.project}-sg-web"
  description = "HTTP repartiteur et SSH bastion"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "HTTP repartiteur"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.lb.id]
  }

  ingress {
    description     = "SSH bastion"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.bastion.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project}-sg-web" }
}

# Base : PostgreSQL depuis le web seulement, aucune sortie
resource "aws_security_group" "rds" {
  name        = "${var.project}-sg-rds"
  description = "PostgreSQL depuis le web"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "PostgreSQL web"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.web.id]
  }

  tags = { Name = "${var.project}-sg-rds" }
}
