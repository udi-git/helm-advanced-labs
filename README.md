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
## Exercise 3: Blue-Green Deployment with Traffic Splitting (`ex3-blue-green/`)

In this exercise I built a Helm chart that manages a Blue-Green deployment using only native Kubernetes resources, NGINX Ingress canary annotations, and Helm hooks (without a service mesh like Istio).

### What's Inside
- **Two Deployments (`blue` & `green`):** Both versions run side by side with separate image tags controlled from `values.yaml`.
- **Traffic Splitting (Services & Ingresses):**
  - A `primary` Service that routes traffic based on the `slot` label (`blue` or `green`), plus a dedicated `green` Service for testing.
  - A primary Ingress pointing to the active Service, and a canary Ingress using `nginx.ingress.kubernetes.io/canary: "true"` and `canary-weight` (0, 10, 50, 100) to gradually send traffic to `green`.
- **Helm Hooks (ordered by `hook-weight`):**
  - `-5` (`pre-upgrade`): Scales up the `green` Deployment to match `blue` and waits until pods are ready (`kubectl rollout status`).
  - `0` (`post-upgrade`): Runs a smoke test against the `green` Service (using `curlimages/curl` as an init container and `busybox` to check status code and response time under 500ms).
  - `5` (`post-upgrade`): If the test passes, patches the primary Service selector to `green` and scales `blue` down to 0.
- **Rollback Option:** Setting `rollback.enabled=true` skips the smoke test/cutover hooks and runs a rollback Job that points the primary Service back to `blue` and scales `green` down to 0.
- **Minimal RBAC:** Hook Jobs run under a dedicated `ServiceAccount` with a namespace-scoped `Role` allowing only `get` and `patch` on Deployments and Services.
- **Monitoring:** Prometheus scrape annotations on both Deployments and a `PrometheusRule` (`CanaryErrorRateHigh`) that alerts when `green`'s 5xx error rate passes the configured threshold.

### Quick Commands
```bash
helm template demo ex3-blue-green
helm template demo ex3-blue-green --set canary.weight=10 | grep "canary-weight"
helm template demo ex3-blue-green --set rollback.enabled=true
helm template demo ex3-blue-green -s templates/hooks.yaml
helm template demo ex3-blue-green -s templates/prometheusrule.yaml
helm lint ex3-blue-green
```
