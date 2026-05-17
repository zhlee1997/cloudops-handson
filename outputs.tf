output "instance_id" {
  value = aws_instance.cloudops_lab.id
}

output "public_ip" {
  value = aws_instance.cloudops_lab.public_ip
}

output "ami_used" {
  value = local.ami_id
}

output "ssh_command" {
  value = "ssh -i ~/.ssh/${var.key_pair_name}.pem ${var.use_rhel ? "ec2-user" : "ec2-user"}@${aws_instance.cloudops_lab.public_ip}"
}

output "web_url" {
  value = "http://${aws_instance.cloudops_lab.public_ip}"
}
