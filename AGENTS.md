# emp-infra

This repository is the GitOps source for one K3s server (`vps-prod`). Flux reads the branch `main` and applies `clusters/vps`. A push to `main` can change production.

## Rules

- This repository is public. Never add a secret value, a `kind: Secret` object, an email address or a private IP address. Secrets are in Doppler. Git contains only `DopplerSecret` objects.
- Never change the cluster by hand (`kubectl apply`, `edit`, `delete`, `helm install`), unless user asks for that exact command.
- Run `./scripts/validate.sh` before each commit. Do not commit if it fails. It needs `kustomize`, `kubeconform` and internet access. It does not connect to the cluster.
- Ask user before each push to `main`.
- Pin each chart and each image to an exact version. Do not use `latest`.

## Layers

| Layer | Folder | Waits for |
|---|---|---|
| `01-controllers` | `infrastructure/controllers` | nothing |
| `02-configs` | `infrastructure/configs` | 01 |
| `03-databases-test` | `databases/test` | 02 |
| `04-databases-prod` | `databases/prod` | 02 |
| `05-monitoring` | `monitoring` | 02 |
| `06-apps-test` | `apps/overlays/test` | 03 |
| `07-apps-prod` | `apps/overlays/prod` | 04 |

Layer 01 installs the operators and their CRDs. An object that uses one of these CRDs goes in layer 02 or later. `suspend: true` in a layer file means that Flux does not apply the layer.

To start a layer, change `suspend` to `false` in one layer file, push, and wait for `Ready` before the next layer. Start layers 06 and 07 only after CI writes a real image tag. The tag `not-released` does not exist.

cloudflared shows `CreateContainerConfigError` until layer 02 is ready. This is correct.

## Do not change without a clear request from user

- `prune: false` in `clusters/vps/04-databases-prod.yaml`.
- The annotation `kustomize.toolkit.fluxcd.io/prune: disabled` on `pg-prod`, on `r2-prod-backups` and on the namespaces.
- `storageClass: local-path-retain` in `pg-prod`.
- The PostgreSQL major version. After the databases exist, a change is a database upgrade.
- The patch in `infrastructure/controllers/doppler-operator/release.yaml` that removes the `Namespace` from the chart. Without it, a Helm uninstall deletes the Doppler tokens.
- `healthChecks` in layer 01. Do not replace it with `wait: true`, because layers 01 and 02 would then block each other.

## Conventions

- All `DopplerSecret` objects have `metadata.namespace: doppler-operator-system`. `spec.managedSecret.namespace` sets the namespace of the result. Do not put them in a folder that sets `namespace:` in `kustomization.yaml`, because Kustomize would change the first value.
- The `be` Deployment has no `replicas` field, because the HPA controls it in prod.
- The `be` container must listen on port 8080, run as user 65532, and answer on `/healthz` and `/readyz`. Its root file system is read-only.
- `DATABASE_URL` comes from the secret that CloudNativePG makes (`pg-test-app`, `pg-prod-app`). Do not add it to Doppler.
- To restart a Deployment when its secret changes, use the annotation `secret.reloader.stakater.com/reload`. Do not use `reloader.stakater.com/secret`.
- Backups use the Barman Cloud plugin (`method: plugin`), not the old `barmanObjectStore` field in the `Cluster`.
- The server has 8 GB RAM. Set memory requests and limits for each new container.
- The CI job of `emp-backend` changes only `newTag` in `apps/overlays/*/kustomization.yaml`.
- Future items get new folders: `databases/shared-redis/`, `infrastructure/controllers/nats/`, `apps/base/cronjobs/`. Do not create them before they are necessary.
- `bootstrap/` contains the two files that a person applies by hand: the Flux Operator values and the `FluxInstance`. Flux does not apply this folder. To upgrade, change the version, then run `helm upgrade` or `kubectl apply` after approval.
- The Flux web page has no login of its own. Cloudflare Access protects it. Never give it an Ingress.
- VictoriaLogs and VictoriaTraces also have no login of their own. Cloudflare Access and their network policies protect them. Never give them an Ingress. Make the Access application before the tunnel route.
- The logs of all pods go to VictoriaLogs. So a program must not write a secret or personal data to its log.
- `logs-collector` must not mount `/var/lib` of the server, because K3s keeps its keys there. When you upgrade the chart, make sure that `defaultVolumes` still replaces the list of the chart.
- `apps/base/be/request-limit.yaml` sets the request limit for each client address. An Ingress uses it with the annotation `router.middlewares: <namespace>-request-limit@kubernetescrd`. If that name is wrong, Traefik does not serve the route.
- `externalTrafficPolicy: Local` in the Traefik settings must stay. Without it, Traefik sees one address for all clients, and one busy client blocks all others.
- The DNS records of `api` and `api-test` are "DNS only" in Cloudflare. If someone turns on the Cloudflare proxy, the limit counts Cloudflare addresses. Change the limit first.
- The dashboards are JSON files in `monitoring/grafana/dashboards/`. Grafana does not save changes that are made in the browser.
- `emp-gitops-bot` commits to `main` after each release of `emp-backend`. Run `git pull --ff-only` before you make a branch.
