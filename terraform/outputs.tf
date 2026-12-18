output "frontend_url" {
  description = "CloudForge URL using the frontend instance's current public IPv4 address"
  value       = "http://${aws_instance.cloudforge_ec2.public_ip}"
}

output "instance_ids" {
  description = "Instance IDs for starting and stopping the stack"
  value       = concat([aws_instance.cloudforge_ec2.id], [for instance in aws_instance.cloudforge_backend : instance.id])
}

output "ansible_inventory" {
  description = "Inventory with current addresses for the frontend and backend hosts"
  value = {
    all = {
      vars = {
        ansible_ssh_common_args      = "-o StrictHostKeyChecking=accept-new"
        ansible_user                 = "ec2-user"
        ansible_ssh_private_key_file = "~/.ssh/cloudforge"
        cloudforge_region            = var.aws_region
        cloudforge_registry          = "${data.aws_caller_identity.current.account_id}.dkr.ecr.${var.aws_region}.amazonaws.com"
        cloudforge_project           = var.project_name
        cloudforge_private_cidr      = var.private_subnet_cidr
      }
      children = {
        frontend = {
          hosts = { frontend = { ansible_host = aws_instance.cloudforge_ec2.public_ip } }
        }
        backends = {
          vars = {
            ansible_ssh_common_args = "-o StrictHostKeyChecking=accept-new -o ProxyCommand='ssh -i ~/.ssh/cloudforge -o IdentitiesOnly=yes -W %h:%p ec2-user@${aws_instance.cloudforge_ec2.public_ip}'"
          }
          hosts = { for service, instance in aws_instance.cloudforge_backend : service => {
            ansible_host       = instance.private_ip
            cloudforge_service = service
          } }
        }
      }
    }
  }
}
