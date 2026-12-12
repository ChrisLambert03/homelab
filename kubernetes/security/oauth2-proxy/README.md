# oauth2-proxy Helm overrides

Settings supplied by LambertLab in [values.yaml](values.yaml).

| Key | Type | Our value | Description |
|-----|------|---------|-------------|
| config.existingSecret | string | `"oauth2-proxy-auth"` | Load the OAuth client ID, client secret, and cookie secret from the existing Kubernetes Secret. |
| extraArgs.cookie-domain | string | `".lambertlab.us"` | Share the authentication cookie across LambertLab subdomains. |
| extraArgs.cookie-secure | string | `"true"` | Mark session cookies Secure so browsers send them over HTTPS. |
| extraArgs.email-domain | string | `"*"` | Accept any email domain from identities authenticated by the configured issuer. |
| extraArgs.oidc-groups-claim | string | `"groups"` | Read group membership from the groups claim returned by the OIDC provider. |
| extraArgs.oidc-issuer-url | string | `"https://login.microsoftonline.com/c8e5d5f1-237a-45a1-a913-5908b6042e39/v2.0"` | Discover OIDC endpoints and signing keys for the configured Microsoft Entra tenant. |
| extraArgs.provider | string | `"oidc"` | Use the generic OpenID Connect provider for Microsoft Entra sign-in. |
| extraArgs.redirect-url | string | `"https://auth.lambertlab.us/oauth2/callback"` | Use the public OAuth callback URL registered with Microsoft Entra. |
| extraArgs.reverse-proxy | string | `"true"` | Use forwarded request information from the reverse proxy when handling redirects and client requests. |
| extraArgs.scope | string | `"openid profile email"` | Request the OpenID Connect identity, profile, and email scopes. |
| extraArgs.skip-provider-button | string | `"true"` | Start the OAuth flow immediately without showing a provider selection page. |
| extraArgs.upstream | string | `"static://202"` | Return a static HTTP 202 from the upstream handler for this authentication-only deployment. |
| extraArgs.whitelist-domain | string | `".lambertlab.us"` | Allow post-authentication redirects to LambertLab subdomains. |
| ingress.className | string | `"traefik"` | Route the Ingress through Traefik. |
| ingress.enabled | bool | `true` | Create an Ingress for the shared OAuth2 Proxy endpoints. |
| ingress.hosts | list | `["auth.lambertlab.us"]` | Serve the OAuth endpoints on the shared authentication hostname. |
| ingress.path | string | `"/oauth2"` | Serve sign-in, callback, and authentication endpoints under /oauth2. |
| ingress.pathType | string | `"Prefix"` | Match the /oauth2 path and its subpaths. |
| replicaCount | int | `1` | Run one OAuth2 Proxy pod. |
