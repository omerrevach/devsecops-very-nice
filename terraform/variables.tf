variable "region" {
  description = "AWS region."
  type        = string
  default     = "us-east-1"
}

variable "instance_type" {
  description = "EC2 size. t3.medium = 2 vCPU / 4 GB, fits k3s + Argo CD + Kyverno."
  type        = string
  default     = "t3.medium"
}

variable "root_volume_gb" {
  description = "Root disk size (GB)."
  type        = number
  default     = 30
}

variable "allowed_http_cidr" {
  description = "Who may reach the app on port 80. Set to YOUR_IP/32; defaults open for convenience."
  type        = string
  default     = "0.0.0.0/0"
}

variable "repo_url" {
  description = "HTTPS URL of the public GitHub repo the instance clones for bootstrap manifests."
  type        = string
  default     = "https://github.com/omerrevach/devsecops-very-nice.git"
}

variable "argocd_chart_version" {
  description = "Pinned Argo CD Helm chart version."
  type        = string
  default     = "7.7.11"
}

variable "kyverno_chart_version" {
  description = "Pinned Kyverno Helm chart version."
  type        = string
  default     = "3.3.4"
}
