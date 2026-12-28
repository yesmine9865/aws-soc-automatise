# Role IAM : acces au bucket sans cle stockee sur les serveurs
locals {
  create_role      = var.instance_profile_name == ""
  instance_profile = local.create_role ? aws_iam_instance_profile.web[0].name : var.instance_profile_name
}

resource "aws_iam_role" "web" {
  count = local.create_role ? 1 : 0
  name  = "${var.project}-web"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy" "web_s3" {
  count = local.create_role ? 1 : 0
  name  = "acces-bucket"
  role  = aws_iam_role.web[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject"]
        Resource = "${aws_s3_bucket.assets.arn}/*"
      },
      {
        Effect   = "Allow"
        Action   = "s3:ListBucket"
        Resource = aws_s3_bucket.assets.arn
      }
    ]
  })
}

resource "aws_iam_instance_profile" "web" {
  count = local.create_role ? 1 : 0
  name  = "${var.project}-web"
  role  = aws_iam_role.web[0].name
}

# Modele des serveurs web
resource "aws_launch_template" "web" {
  name_prefix            = "${var.project}-web-"
  image_id               = data.aws_ami.ubuntu.id
  instance_type          = "t3.micro"
  key_name               = aws_key_pair.lab.key_name
  vpc_security_group_ids = [aws_security_group.web.id]

  iam_instance_profile {
    name = local.instance_profile
  }

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  block_device_mappings {
    device_name = "/dev/sda1"

    ebs {
      volume_type = "gp3"
      volume_size = 8
      encrypted   = true
    }
  }

  lifecycle {
    ignore_changes = [image_id]
  }
}

# Repartiteur interne a adresses fixes : cible du NAT du pare-feu
resource "aws_lb" "web" {
  name                             = "${var.project}-nlb"
  internal                         = true
  load_balancer_type               = "network"
  security_groups                  = [aws_security_group.lb.id]
  enable_cross_zone_load_balancing = true

  subnet_mapping {
    subnet_id            = aws_subnet.this["app-a"].id
    private_ipv4_address = cidrhost(aws_subnet.this["app-a"].cidr_block, 20)
  }

  subnet_mapping {
    subnet_id            = aws_subnet.this["app-b"].id
    private_ipv4_address = cidrhost(aws_subnet.this["app-b"].cidr_block, 20)
  }
}

resource "aws_lb_target_group" "web" {
  name     = "${var.project}-web"
  port     = 80
  protocol = "TCP"
  vpc_id   = aws_vpc.main.id

  health_check {
    protocol = "HTTP"
    path     = "/"
  }
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.web.arn
  port              = 80
  protocol          = "TCP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.web.arn
  }
}

# 2 serveurs web, un par zone
resource "aws_autoscaling_group" "web" {
  name                = "${var.project}-web"
  min_size            = 1
  desired_capacity    = 2
  max_size            = 3
  vpc_zone_identifier = [aws_subnet.this["app-a"].id, aws_subnet.this["app-b"].id]
  target_group_arns   = [aws_lb_target_group.web.arn]
  health_check_type   = "EC2"
  depends_on          = [aws_network_interface.fw_lan, aws_lb.web]

  launch_template {
    id      = aws_launch_template.web.id
    version = aws_launch_template.web.latest_version
  }

  tag {
    key                 = "Name"
    value               = "${var.project}-web"
    propagate_at_launch = true
  }
}
