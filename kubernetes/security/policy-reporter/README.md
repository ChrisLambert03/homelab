# policy-reporter Helm overrides

Settings supplied by LambertLab in [values.yaml](values.yaml).

| Key | Type | Our value | Description |
|-----|------|---------|-------------|
| nodeSelector | object | `{"kubernetes.io/os":"linux","node-role.kubernetes.io/control-plane":""}` | Pin Policy Reporter core pod to the downstairs control-plane nodes. |
| plugin.kyverno.enabled | bool | `true` | Enable the Kyverno plugin to display policy definitions and details in the UI. |
| plugin.kyverno.nodeSelector | object | `{"kubernetes.io/os":"linux","node-role.kubernetes.io/control-plane":""}` | Pin Kyverno plugin pod to the downstairs control-plane nodes. |
| plugin.kyverno.tolerations | list | `[{"effect":"NoSchedule","key":"node-role.kubernetes.io/control-plane","operator":"Exists"}]` | Allow scheduling on control-plane nodes with the NoSchedule taint. |
| plugin.trivy.enabled | bool | `true` | Enable the built-in Trivy plugin to display Trivy Operator reports in the same UI. |
| plugin.trivy.nodeSelector | object | `{"kubernetes.io/os":"linux","node-role.kubernetes.io/control-plane":""}` | Pin Trivy plugin pod to the downstairs control-plane nodes. |
| plugin.trivy.tolerations | list | `[{"effect":"NoSchedule","key":"node-role.kubernetes.io/control-plane","operator":"Exists"}]` | Allow scheduling on control-plane nodes with the NoSchedule taint. |
| rest.enabled | bool | `true` | Enable the REST API consumed by Policy Reporter UI. |
| tolerations | list | `[{"effect":"NoSchedule","key":"node-role.kubernetes.io/control-plane","operator":"Exists"}]` | Allow scheduling on control-plane nodes with the NoSchedule taint. |
| ui.enabled | bool | `true` | Enable the Policy Reporter web dashboard. |
| ui.ingress.annotations."traefik.ingress.kubernetes.io/router.entrypoints" | string | `"web,websecure"` | Route HTTP and HTTPS entrypoints through Traefik. |
| ui.ingress.annotations."traefik.ingress.kubernetes.io/router.middlewares" | string | `"default-https-redirect@kubernetescrd,default-admin-only-access@kubernetescrd"` | Enforce HTTPS redirect and Entra OAuth2 admin-only access. |
| ui.ingress.className | string | `"traefik"` | Use the Traefik ingress controller. |
| ui.ingress.enabled | bool | `true` | Expose Policy Reporter UI through Traefik. |
| ui.ingress.hosts[0].host | string | `"policy-reporter.lambertlab.us"` |  |
| ui.ingress.hosts[0].paths[0].path | string | `"/"` |  |
| ui.ingress.hosts[0].paths[0].pathType | string | `"ImplementationSpecific"` |  |
| ui.nodeSelector | object | `{"kubernetes.io/os":"linux","node-role.kubernetes.io/control-plane":""}` | Pin Policy Reporter UI pod to the downstairs control-plane nodes. |
| ui.tolerations | list | `[{"effect":"NoSchedule","key":"node-role.kubernetes.io/control-plane","operator":"Exists"}]` | Allow scheduling on control-plane nodes with the NoSchedule taint. |
