# emp-infra

GitOps source for the Events Platform: one K3s server, with the environments `test` and `prod`. Flux applies `clusters/vps` from the branch `main`.

- `bootstrap`: the Flux Operator values and the `FluxInstance`. A person applies them by hand, not Flux
- `clusters/vps`: the seven Flux layers and their order
- `infrastructure/controllers`: operators and their CRDs
- `infrastructure/configs`: namespaces, storage, secrets from Doppler, certificate issuers, Traefik settings
- `databases`: PostgreSQL for `test` and `prod`
- `monitoring`: VictoriaMetrics, Grafana and its dashboards, VictoriaLogs with its collector, and VictoriaTraces
- `apps`: the backend, with one base and one overlay for each environment

These web pages are behind Cloudflare Access:

| Page | Address |
|---|---|
| Flux | `https://flux.eventmanagers.fyi` |
| Grafana, metrics for 14 days | `https://grafana.eventmanagers.fyi` |
| Logs of all pods, 14 days | `https://logs.eventmanagers.fyi/select/vmui` |
| Traces of the backend, 7 days | `https://traces.eventmanagers.fyi/select/vmui` |

`test` and `prod` use the same installation. Select one of them with a filter:

- Logs: `{kubernetes.pod_namespace="prod"}`
- Traces: `"resource_attr:deployment.environment.name":="prod"`

To see the state of the layers, run `flux get kustomizations`.

Check all layers before a commit: `./scripts/validate.sh`. It needs `kustomize` and `kubeconform`.
