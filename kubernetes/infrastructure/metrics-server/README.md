# metrics-server Helm overrides

Settings supplied by LambertLab in [values.yaml](values.yaml).

| Key | Type | Our value | Description |
|-----|------|---------|-------------|
| args | list | `["--kubelet-insecure-tls"]` | Skip kubelet serving certificate verification when Metrics Server collects node and pod metrics. |
