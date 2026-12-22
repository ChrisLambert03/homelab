# cert-manager Helm overrides

Settings supplied by LambertLab in [values.yaml](values.yaml).

| Key | Type | Our value | Description |
|-----|------|---------|-------------|
| crds.enabled | bool | `true` | Install the custom resource definitions for cert-manager resources such as Certificates and Issuers. |
| extraArgs | list | `["--dns01-recursive-nameservers-only","--dns01-recursive-nameservers=1.1.1.1:53,8.8.8.8:53"]` | Bypass cluster split-horizon CoreDNS for ACME DNS-01 propagation checks. |
