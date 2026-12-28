module "ec2" {
  source = "./modules/ec2"

  name                  = "devsecops-very-nice"
  instance_type         = var.instance_type
  root_volume_gb        = var.root_volume_gb
  allowed_http_cidr     = var.allowed_http_cidr
  repo_url              = var.repo_url
  argocd_chart_version  = var.argocd_chart_version
  kyverno_chart_version = var.kyverno_chart_version
}
