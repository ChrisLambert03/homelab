# trivy-operator Helm overrides

Settings supplied by LambertLab in [values.yaml](values.yaml).

| Key | Type | Our value | Description |
|-----|------|---------|-------------|
| operator.builtInTrivyServer | bool | `true` | Use the chart's in-cluster Trivy server for client/server scanning. |
| operator.configAuditScannerEnabled | bool | `true` | Audit Kubernetes resource configurations for misconfigurations. |
| operator.exposedSecretScannerEnabled | bool | `true` | Scan workload container images for exposed secrets. |
| operator.rbacAssessmentScannerEnabled | bool | `true` | Check Kubernetes RBAC roles and bindings for risky permissions. |
| operator.scanJobsConcurrentLimit | int | `1` | Limit Trivy Operator to one scan job at a time to cap concurrent scan load. |
| operator.scannerReportTTL | string | `"24h"` | Set scanner reports to expire after 24 hours. |
| operator.vulnerabilityScannerEnabled | bool | `true` | Scan workload container images for known vulnerabilities. |
| trivy.ignoreUnfixed | bool | `true` | Exclude vulnerabilities that have no available fix from scan results. |
| trivy.storageClassEnabled | bool | `false` | Use ephemeral storage for the Trivy server instead of a persistent volume. |
