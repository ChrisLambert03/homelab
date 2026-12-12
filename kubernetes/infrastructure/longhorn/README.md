# longhorn Helm overrides

Settings supplied by LambertLab in [values.yaml](values.yaml).

| Key | Type | Our value | Description |
|-----|------|---------|-------------|
| defaultSettings.concurrentAutomaticEngineUpgradePerNodeLimit | int | `1` | Limit automatic volume engine upgrades to one concurrent upgrade per node. |
| preUpgradeChecker.jobEnabled | bool | `false` | Skip the Helm pre-upgrade checker Job because Argo CD handles Helm hooks differently. Longhorn Manager still performs its upgrade validation. See https://longhorn.io/docs/1.13.0/deploy/install/install-with-argocd/. |
