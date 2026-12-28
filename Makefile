# Set these before running: the S3 bucket for Terraform state, and the region.
STATE_BUCKET ?= CHANGE-ME-devsecops-very-nice-tfstate
REGION       ?= us-east-1

.PHONY: help state-bucket tf-init tf-apply tf-destroy ssm argocd-ui argocd-pass

help:
	@echo "make state-bucket  - create the S3 bucket for TF state (run once)"
	@echo "make tf-init       - terraform init (S3 backend)"
	@echo "make tf-apply      - provision EC2 + bootstrap k3s/ArgoCD/Kyverno"
	@echo "make tf-destroy    - tear everything down"
	@echo "make ssm           - log into the box via SSM (no SSH)"
	@echo "make argocd-ui     - print the Argo CD UI URL (served via Traefik)"
	@echo "make argocd-pass   - print the initial Argo CD admin password"

# Create the state bucket: versioned, encrypted, private.
state-bucket:
	aws s3api create-bucket --bucket $(STATE_BUCKET) --region $(REGION) \
		$(if $(filter us-east-1,$(REGION)),,--create-bucket-configuration LocationConstraint=$(REGION))
	aws s3api put-bucket-versioning --bucket $(STATE_BUCKET) \
		--versioning-configuration Status=Enabled
	aws s3api put-bucket-encryption --bucket $(STATE_BUCKET) \
		--server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
	aws s3api put-public-access-block --bucket $(STATE_BUCKET) \
		--public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true

tf-init:
	cd terraform && terraform init \
		-backend-config="bucket=$(STATE_BUCKET)" \
		-backend-config="region=$(REGION)"

tf-apply:
	cd terraform && terraform apply

tf-destroy:
	cd terraform && terraform destroy

ssm:
	aws ssm start-session --target $$(cd terraform && terraform output -raw instance_id)

# Argo CD UI is served through Traefik; this just prints the URL.
argocd-ui:
	@cd terraform && terraform output -raw argocd_url && echo "   (user: admin)"

argocd-pass:
	aws ssm start-session --target $$(cd terraform && terraform output -raw instance_id) \
		--document-name AWS-StartInteractiveCommand \
		--parameters '{"command":["sudo KUBECONFIG=/etc/rancher/k3s/k3s.yaml kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath={.data.password} | base64 -d; echo"]}'
