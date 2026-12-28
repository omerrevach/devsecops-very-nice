variable "name" {
  type = string
}

variable "instance_type" {
  type = string
}

variable "root_volume_gb" {
  type = number
}

variable "allowed_http_cidr" {
  type = string
}

variable "repo_url" {
  type = string
}

variable "argocd_chart_version" {
  type = string
}

variable "kyverno_chart_version" {
  type = string
}
