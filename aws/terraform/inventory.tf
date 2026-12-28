# Adresses des serveurs crees par l'Auto Scaling Group
data "aws_instances" "web" {
  instance_tags = {
    "aws:autoscaling:groupName" = aws_autoscaling_group.web.name
  }

  instance_state_names = ["running"]
  depends_on           = [aws_autoscaling_group.web]
}

# Inventaire Ansible ecrit automatiquement
resource "local_file" "inventory" {
  filename        = "${path.module}/../ansible/inventory.ini"
  file_permission = "0644"

  content = templatefile("${path.module}/inventory.tftpl", {
    bastion_ip  = aws_instance.bastion.public_ip
    firewall_ip = tolist(aws_network_interface.fw_wan.private_ips)[0]
    web_ips     = sort(data.aws_instances.web.private_ips)
    lb_ip       = cidrhost(aws_subnet.this["app-a"].cidr_block, 20)
    db_host     = aws_db_instance.postgres.address
    db_user     = var.db_username
    s3_bucket   = aws_s3_bucket.assets.bucket
    aws_region  = var.region
    soc         = { for nom, vm in aws_instance.soc : nom => vm.private_ip }
  })
}
