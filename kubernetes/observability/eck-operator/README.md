# eck-operator Helm overrides

Settings supplied by LambertLab in [values.yaml](values.yaml).

| Key | Type | Our value | Description |
|-----|------|---------|-------------|
| installCRDs | bool | `true` | Install the ECK custom resource definitions for Elastic Stack workloads. |
| replicaCount | int | `1` | Run one ECK operator replica to reconcile Elastic Stack resources. |
| resources.limits.cpu | string | `"1000m"` | Cap the ECK operator at one CPU. |
| resources.limits.memory | string | `"1Gi"` | Cap the ECK operator at 1 GiB of memory. |
| resources.requests.cpu | string | `"100m"` | Request 100 millicores for the ECK operator. |
| resources.requests.memory | string | `"150Mi"` | Request 150 MiB of memory for the ECK operator. |
