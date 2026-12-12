# argocd Helm overrides

Settings supplied by LambertLab in [values.yaml](values.yaml).

| Key | Type | Our value | Description |
|-----|------|---------|-------------|
| applicationSet.replicas | int | `2` | Run two ApplicationSet controller replicas so reconciliation can fail over. |
| configs.cm."admin.enabled" | bool | `false` | Disable sign-in with the built-in Argo CD admin account. |
| configs.cm."exec.enabled" | bool | `true` | Enable the web terminal for users whose Argo CD RBAC grants exec access. |
| configs.cm."oidc.config" | string | `"name: Microsoft\nissuer: https://login.microsoftonline.com/c8e5d5f1-237a-45a1-a913-5908b6042e39/v2.0\nclientID: af5766ad-cdf1-4173-80ab-f402147662bd\nclientSecret: $oidc.azure.clientSecret\nrefreshTokenThreshold: 5m\nrequestedIDTokenClaims:\n  groups:\n    essential: true\nrequestedScopes:\n  - openid\n  - profile\n  - email\n  - offline_access\n"` | Configure Microsoft Entra as the OIDC provider using a Secret reference for the client secret. Request identity and group claims for RBAC, and request offline access so ID tokens can refresh five minutes before expiration. |
| configs.cm.url | string | `"https://argocd.lambertlab.us"` | Set the external Argo CD URL used for links and the OIDC callback. |
| configs.params."applicationsetcontroller.log.format" | string | `"json"` | Emit structured JSON from the ApplicationSet controller. |
| configs.params."controller.diff.server.side" | string | `"true"` | Compute Application diffs using Kubernetes server-side apply dry runs. |
| configs.params."controller.log.format" | string | `"json"` | Emit structured JSON from the application controller. |
| configs.params."reposerver.log.format" | string | `"json"` | Emit structured JSON from the repo-server. |
| configs.params."server.log.format" | string | `"json"` | Emit structured JSON from the API server. |
| configs.rbac."policy.csv" | string | `"g, \"4b93aed7-18bd-4f3d-bdac-2cf2e869d34f\", role:admin\n"` | Grant the Argo CD administrator role to members of the configured Entra group. |
| configs.rbac."policy.default" | string | `""` | Leave the default role empty so sign-in alone grants no Argo CD permissions. |
| configs.rbac.scopes | string | `"[groups, email]"` | Include the groups and email claims when matching Argo CD RBAC policies. |
| controller.replicas | int | `1` | Run one application controller replica to monitor and reconcile Applications. |
| dex.enabled | bool | `false` | Disable Dex because Argo CD connects directly to Microsoft Entra over OIDC. |
| redis-ha.enabled | bool | `true` | Deploy the highly available Redis backend for Argo CD's cache. |
| repoServer.replicas | int | `2` | Run two repo-server replicas to fetch sources and generate manifests. |
| server.replicas | int | `2` | Run two API server replicas to serve the web UI and API. |
