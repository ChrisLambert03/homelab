# headlamp Helm overrides

Settings supplied by LambertLab in [values.yaml](values.yaml).

| Key | Type | Our value | Description |
|-----|------|---------|-------------|
| affinity | object | `{"nodeAffinity":{"requiredDuringSchedulingIgnoredDuringExecution":{"nodeSelectorTerms":[{"matchExpressions":[{"key":"kubernetes.io/hostname","operator":"In","values":["opti74","opti76","optiplex"]}]}]}}}` | Keep Headlamp on the Gigabit-connected nodes alongside the API server. |
| clusterRoleBinding.create | bool | `false` | Skip the chart's default cluster-admin binding for the Headlamp pod's service account. With Entra OIDC, the Kubernetes API applies RBAC using each signed-in user's token and groups. |
| config.inCluster | bool | `true` | Configure Headlamp to connect to the Kubernetes cluster where it runs. |
| config.inClusterContextName | string | `"homelab-cluster"` | Display the in-cluster Kubernetes context under this name in Headlamp. |
| config.oidc.callbackURL | string | `"https://headlamp.lambertlab.us/oidc-callback"` | Set the public callback URL registered with Microsoft Entra. |
| config.oidc.externalSecret.enabled | bool | `true` | Load OIDC settings from an existing Kubernetes Secret. |
| config.oidc.externalSecret.hasScopes | bool | `true` | Read the OIDC scopes from the Secret so Headlamp can request an Entra refresh token. |
| config.oidc.externalSecret.name | string | `"headlamp-oidc-secret"` | Reference the Secret populated by External Secrets Operator. |
| config.oidc.secret.create | bool | `false` | Skip creation of a chart-managed OIDC Secret. |
| config.oidc.usePKCE | bool | `true` | Use Proof Key for Code Exchange (PKCE) for the OIDC authorization flow. |
| config.watchPlugins | bool | `true` | Reload plugins when their installed files change. |
| ingress.enabled | bool | `false` | Use the separately managed ingress.yaml for the Headlamp hostname. |
| pluginsManager.configContent | string | `"plugins:\n  - name: kubevirt\n    source: https://artifacthub.io/packages/headlamp/headlamp-kubevirt/headlamp_kubevirt\n    version: 0.3.1\n  - name: trivy\n    source: https://artifacthub.io/packages/headlamp/headlamp-trivy/headlamp_trivy\n    version: 0.3.2\n  - name: cert-manager\n    source: https://artifacthub.io/packages/headlamp/headlamp-plugins/headlamp_cert-manager\n    version: 0.1.1\n  - name: argocd\n    source: https://artifacthub.io/packages/headlamp/headlamp-plugins/headlamp_argocd\n    version: 0.1.0-alpha\ninstallOptions:\n  parallel: true\n  maxConcurrent: 2\n"` | Install the pinned KubeVirt, Trivy, cert-manager, and Argo CD plugins from Artifact Hub, with up to two installations running in parallel. |
| pluginsManager.enabled | bool | `true` | Run the plugin manager sidecar to install and maintain Headlamp plugins. |
