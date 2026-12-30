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
-------------------------------------------------------------------
## Exercise 2: Library Chart & Umbrella Chart (`ex2-umbrella/`)

Modular Helm architecture managing 4 microservices (`auth-service`, `user-service`, `payment-service`, `notification-service`) with zero YAML duplication:

- **Library Chart (`common-lib/`):** `type: library` chart holding shared named templates in `_helpers.tpl` (`labels`, `deployment`, `service`, `networkpolicy`, `podantiaffinity`). Packaged with `helm package`.
- **Sub-Charts (`services/`):** Each service calls `common-lib` templates using `include ... | nindent` instead of duplicating YAML. `payment-service` adds a `PodDisruptionBudget` (`minAvailable: 2`).
- **Umbrella Chart (`platform-app/`):** Orchestrates all 4 services as dependencies with centralized `values.yaml` and a `condition` flag (`notification-service.enabled`) to toggle services on/off.
- **Validation:** Passed `helm lint`, verified 4 Deployments / 4 Services / 4 NetworkPolicies / 1 PDB (dropping to 3 each when `notification-service.enabled=false`), and confirmed label propagation (`company: my-org`) across all resources via `helm dependency update`.

### Quick Commands
```bash
helm template platform ex2-umbrella/platform-app
helm template platform ex2-umbrella/platform-app --set notification-service.enabled=false
helm lint ex2-umbrella/platform-app
```
------------------------------------------------------------------------
