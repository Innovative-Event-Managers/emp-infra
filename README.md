# emp-infra

GitOps source for the Events Platform: one K3s server, with the environments `test` and `prod`. Flux applies `clusters/vps` from the branch `main`.

- `clusters/vps`: the seven Flux layers and their order
- `infrastructure/controllers`: operators and their CRDs
- `infrastructure/configs`: namespaces, storage, secrets from Doppler, certificate issuers, Traefik settings
- `databases`: PostgreSQL for `test` and `prod`
- `monitoring`: metrics and Grafana
- `apps`: the backend, with one base and one overlay for each environment

Check all layers before a commit: `./scripts/validate.sh`. It needs `kustomize` and `kubeconform`.
