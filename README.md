# devsecops-very-nice

A simple, trusted path from commit to cluster:

**build → scan → sign → GitOps deploy → cluster only runs signed images.**

Everything runs on **one EC2 box** (k3s). The only outside services are GitHub
(code + CI) and GHCR (the image registry).

```
commit ─► GitHub Actions ─► GHCR (signed image)
             (scan + sign)        │
                                  ▼
          dev branch ─► Argo CD ─► dev namespace
          prod branch ─► Argo CD ─► prod namespace
                                  │
                      Kyverno: signed by our CI?  no ─► blocked
```

One repo. `dev` and `prod` are branches. The Helm chart is the same on both;
only the per-env values file differs. Promote dev → prod with a pull request.
Roll back with `git revert`.

## How it works

1. **CI** (`.github/workflows/ci.yaml`): scan secrets (gitleaks) → build →
   scan image (Trivy) → push to GHCR → **sign with cosign** → write the signed
   digest into `deploy/app/values.yaml`.
2. **Argo CD** watches the branch and deploys the chart. It auto-reverts manual
   changes (`selfHeal`) so git stays the source of truth.
3. **Kyverno** checks every pod: if the image wasn't signed by our CI, it's
   rejected.

### Signing with no keys and no secrets

We use **keyless cosign**. GitHub hands the workflow a short-lived OIDC identity
(`id-token: write`), cosign uses it to get a 10-minute signing certificate from
Sigstore, and the signature is recorded in a public log. Kyverno later checks
that the signature came from **our** workflow. There is **no signing key and no
hand-made secret** — GitHub's built-in `GITHUB_TOKEN` and OIDC do everything.

## Helm layout

```
deploy/app/
  values.yaml        # shared defaults + the image digest (CI updates this)
  values-dev.yaml    # dev overrides
  values-prod.yaml   # prod overrides
  templates/         # deployment + service (non-root, read-only fs, limits)
```

## Setup

Replace `omerrevach` with your GitHub user first: `grep -rl omerrevach .`
You'll need the AWS CLI and the SSM `session-manager-plugin` installed locally.

1. Push the repo to GitHub (public), with `dev` and `prod` branches.
2. Push an app change to `dev` → CI builds, signs, and writes the digest.
3. Bring up the cluster:
   ```bash
   cp terraform/terraform.tfvars.example terraform/terraform.tfvars   # set repo_url
   make state-bucket STATE_BUCKET=your-unique-bucket-name   # once
   make tf-init      STATE_BUCKET=your-unique-bucket-name
   make tf-apply
   ```
   The box installs k3s + Argo CD + Kyverno and applies the Argo apps.
4. Paste the ingress hosts from `cd terraform && terraform output` into
   `values-dev.yaml` / `values-prod.yaml` (`ingress.host`) and commit, so the
   app gets a browsable URL.
5. `make ssm` to log into the box (no SSH); `make argocd-ui` to watch it sync.
6. Promote: open a PR from `dev` to `prod`.

### Access

No SSH and no open ports. We log in with **SSM Session Manager** (IAM-controlled,
audit-logged). Terraform state lives in **S3** with native locking.

## Terraform layout

```
terraform/
  backend.tf            # S3 state + lock
  main.tf               # calls the ec2 module
  variables.tf outputs.tf providers.tf
  modules/ec2/          # the instance, its SSM role, security group, bootstrap
```

## See the app working

The app serves a small page showing its **environment** and a **color/version**
(both live in the code, so they change when a new image is deployed).

It's reached through **Traefik** (k3s's built-in ingress) at the EC2 Elastic IP,
using free `nip.io` hostnames so dev and prod share one IP — Traefik routes by
the `Host` header. No ALB, no tunnel.

After the cluster is up, `terraform output` prints the two hostnames. Paste them
into the ingress host of each env and commit:

```
# deploy/app/values-dev.yaml   ->  ingress.host: dev.<EIP>.nip.io
# deploy/app/values-prod.yaml  ->  ingress.host: prod.<EIP>.nip.io
```

Argo CD then creates the ingress and you open in a browser:

```
http://dev.<EIP>.nip.io
http://prod.<EIP>.nip.io
```

Port 80 is restricted to `allowed_http_cidr` (set it to your IP). The Argo CD
admin UI is never exposed — reach it only via `make argocd-ui` over SSM.

## Moving a change from dev to prod

1. Edit `COLOR` or `VERSION` in `app/main.py`, push to `dev`.
2. CI builds → scans → signs → writes the new digest to `values.yaml` on `dev`.
3. Argo CD deploys it to **dev** — the page changes.
4. Open a PR `dev → prod` and **Squash and merge**. Argo CD deploys the same
   signed image to **prod** — the page changes there too. The change has moved,
   as one reviewed step. (Squash keeps prod as one commit per release, so
   rollback is a clean `git revert`.)

## Operating it

**Someone changes the cluster by hand (drift):**

```bash
kubectl -n prod scale deploy/devsecops-very-nice --replicas=5
kubectl -n prod get deploy -w
```
Argo CD (`selfHeal: true`) sees the live state no longer matches git and puts it
back to the committed value within seconds. Git stays the source of truth.

**Roll back a bad release:**

```bash
# on the prod branch, undo the commit that set the bad image digest
git checkout prod
git revert --no-edit HEAD
git push origin prod
```
Argo CD syncs prod back to the previous **signed** image and the page reverts.
Rollback is just a normal, audited git change. (Argo CD's UI also has a
History / Rollback button as a break-glass backup.)

**Bonus — supply chain enforced:** try to run an unsigned build of our image:

```bash
kubectl -n dev run fake --image=ghcr.io/omerrevach/devsecops-very-nice:fake
# Error ... admission webhook denied: failed to verify image ... no signature
```
Kyverno rejects it because it isn't signed by our pipeline. The policy is scoped
to our own images (`ghcr.io/omerrevach/devsecops-very-nice*`) on purpose — we
enforce the supply chain we own; third-party images (nginx, etc.) aren't governed
by this rule, which keeps the policy simple and the cluster unbroken.

## In the client's AWS prod (not built, just the mapping)

GHCR → ECR, keyless → cosign with a KMS key, same Argo CD + Kyverno on EKS.

## Teardown

```bash
make tf-destroy
```
