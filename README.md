# Multi-Environment Helm Chart (myapp)

A Helm chart deploying a three-tier application across `dev`, `staging`, and `prod` environments using separate values files.

## Environments
- **dev**: Internal DB (`StatefulSet`), 1 backend replica, no HPA/TLS/backups/monitoring.
- **staging**: Internal DB, 2 backend replicas, Ingress with TLS.
- **prod**: External DB (`ConfigMap`), 4 backend replicas, HPA (with `required` checks), Ingress with TLS, daily CronJob backup (default `0 3 * * *`), Prometheus `ServiceMonitor`.

## Validation
```bash
helm lint ./myapp -f ./myapp/values-dev.yaml
helm lint ./myapp -f ./myapp/values-staging.yaml
helm lint ./myapp -f ./myapp/values-prod.yaml
helm template prod-app ./myapp -f ./myapp/values-prod.yaml
```
