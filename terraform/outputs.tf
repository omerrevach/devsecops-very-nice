output "instance_id" {
  description = "EC2 instance ID (used by SSM)."
  value       = module.ec2.instance_id
}

output "ssm_login" {
  description = "Log into the box (no SSH, no keys)."
  value       = "aws ssm start-session --target ${module.ec2.instance_id}"
}

# Paste these two hostnames into values-dev.yaml / values-prod.yaml (ingress.host),
# then commit, so Argo CD creates the ingress and the URLs below work.
output "ingress_host_dev" {
  value = "dev.${module.ec2.public_ip}.nip.io"
}

output "ingress_host_prod" {
  value = "prod.${module.ec2.public_ip}.nip.io"
}

output "app_urls" {
  value = "dev:  http://dev.${module.ec2.public_ip}.nip.io   prod: http://prod.${module.ec2.public_ip}.nip.io"
}

output "argocd_url" {
  description = "Argo CD UI through Traefik (user: admin)."
  value       = "http://argocd.${module.ec2.public_ip}.nip.io"
}
