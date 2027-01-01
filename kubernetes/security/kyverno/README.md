# kyverno Helm overrides

Settings supplied by LambertLab in [values.yaml](values.yaml).

| Key | Type | Our value | Description |
|-----|------|---------|-------------|
| admissionController.replicas | int | `2` | Run two admission controller replicas across control-plane nodes to prevent webhook deadlocks during single-node outages. |
| backgroundController.replicas | int | `1` | Run a single background controller replica for audit and generate reconciliation. |
| cleanupController.replicas | int | `1` | Run a single cleanup controller replica. |
| config.preserve | bool | `false` | Disable Helm post-delete hook so Argo CD App-of-Apps stays cleanly synced. |
| config.webhookLabels | object | `{"app.kubernetes.io/managed-by":"argocd"}` | Label Kyverno-managed webhooks for Argo CD ServerSideDiff tracking. |
| global.nodeSelector."kubernetes.io/os" | string | `"linux"` | Restrict Kyverno pods to Linux nodes. |
| global.nodeSelector."node-role.kubernetes.io/control-plane" | string | `""` | Pin Kyverno controllers to the downstairs control-plane nodes near kube-apiserver. |
| global.tolerations | list | `[{"effect":"NoSchedule","key":"node-role.kubernetes.io/control-plane","operator":"Exists"}]` | Allow scheduling on control-plane nodes with the NoSchedule taint. |
| reportsController.replicas | int | `1` | Run a single reports controller replica for PolicyReport objects. |
