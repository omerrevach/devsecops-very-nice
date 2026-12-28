# State in S3 with native locking (use_lockfile, Terraform >= 1.10 — no DynamoDB).
# bucket and region are passed at init time:
#   terraform init -backend-config="bucket=NAME" -backend-config="region=us-east-1"
terraform {
  backend "s3" {
    key          = "devsecops-very-nice/terraform.tfstate"
    encrypt      = true
    use_lockfile = true
  }
}
