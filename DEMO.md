# Demo runbook

Live on the local k3d cluster. Open the URLs in a browser; run the commands in a terminal.

## 1. See the apps

| URL | Shows |
|---|---|
| http://dev.127.0.0.1.nip.io | dev app (currently **green v2**) |
| http://prod.127.0.0.1.nip.io | prod app (currently **blue v1**) |
| http://argocd.127.0.0.1.nip.io | Argo CD UI (user `admin`) |

The page shows the **environment** (dev/prod) and a **color + version** that are
baked into the signed image.

## 2. See Argo CD managing it

In the Argo CD UI you'll see three Applications: `very-nice-dev`,
`very-nice-prod`, `platform-policies`. Click one to see the tree
(Application → Deployment → ReplicaSet → Pods) and the git source it syncs from.

Or in the terminal:
```bash
kubectl get applications -n argocd
```
Each has `selfHeal: true` — that's what makes Argo revert manual changes.

## 3. Operation 1 — someone changes the cluster by hand (drift)

```bash
# change it by hand:
kubectl -n dev scale deploy/devsecops-very-nice --replicas=4

# watch Argo put it back to 1 (the value in git) within seconds:
kubectl -n dev get deploy devsecops-very-nice -w
```
Git is the source of truth; the manual change doesn't survive.

## 4. Operation 2 — roll back a bad release

Prod is blue v1. We deploy a "bad" release (green v2), then roll it back.

```bash
cd <repo>
git checkout prod && git pull -q

# promote the image that's on dev (one line — a real promotion is a PR dev->prod)
NEW=$(git show origin/dev:deploy/app/values.yaml | grep -oE 'sha256:[a-f0-9]+')
sed -i "s|digest: .*|digest: \"$NEW\"|" deploy/app/values.yaml
git commit -am "promote $NEW to prod" && git push

# watch prod turn GREEN (http://prod.127.0.0.1.nip.io) within ~30s
```

Now roll it back:
```bash
git revert --no-edit HEAD && git push
# watch prod turn back to BLUE v1 — rollback is just an audited git revert
```

(Argo CD's UI also has a History / Rollback button as a break-glass backup.)

## 5. Bonus — supply chain is enforced

```bash
# an unsigned build of our image is rejected by Kyverno:
kubectl -n dev run fake --image=ghcr.io/omerrevach/devsecops-very-nice:fake
# -> admission webhook denied: failed to verify image ... no signature

# and the policy itself is GitOps-managed: delete it, Argo recreates it
kubectl delete clusterpolicy verify-image-signatures
kubectl get clusterpolicy        # back within seconds
```

## Note on sync speed

Argo polls git every ~3 min. To make a change appear immediately in the demo:
```bash
kubectl -n argocd annotate app very-nice-prod argocd.argoproj.io/refresh=hard --overwrite
```
