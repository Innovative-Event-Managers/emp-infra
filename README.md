# emp-infra

GitOps source for the Events Platform: one K3s server, with the environments `test` and `prod`. Flux applies `clusters/vps` from the branch `main`.

- `bootstrap`: the Flux Operator values and the `FluxInstance`. A person applies them by hand, not Flux
- `clusters/vps`: the seven Flux layers and their order
- `infrastructure/controllers`: operators and their CRDs
- `infrastructure/configs`: namespaces, storage, secrets from Doppler, certificate issuers, Traefik settings
- `databases`: PostgreSQL for `test` and `prod`
- `monitoring`: VictoriaMetrics, Grafana and its dashboards
- `apps`: the backend, with one base and one overlay for each environment

Flux and Grafana have web pages behind Cloudflare Access: `https://flux.eventmanagers.fyi` and `https://grafana.eventmanagers.fyi`.

To see the state of the layers, run `flux get kustomizations`.

Check all layers before a commit: `./scripts/validate.sh`. It needs `kustomize` and `kubeconform`.
