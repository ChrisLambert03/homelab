# guacamole Helm overrides

Settings supplied by LambertLab in [values.yaml](values.yaml).

| Key | Type | Our value | Description |
|-----|------|---------|-------------|
| extraInitContainers | list | `[{"command":["sh","-c","cp $JAVA_HOME/lib/security/cacerts /custom-truststore/custom-cacerts\nkeytool -importcert -noprompt \\\n  -alias ad-root-ca \\\n  -file /certs/ad-root-ca.crt \\\n  -keystore /custom-truststore/custom-cacerts \\\n  -storepass changeit\n"],"image":"eclipse-temurin:21-jre-alpine","name":"inject-ca-cert","volumeMounts":[{"mountPath":"/certs/ad-root-ca.crt","name":"ad-ca-volume","subPath":"ad-root-ca.crt"},{"mountPath":"/custom-truststore","name":"truststore-volume"}]}]` | Copy Java's default truststore and add the internal AD root CA before Guacamole starts. |
| extraVolumeMounts | list | `[{"mountPath":"/etc/ssl/certs/java","name":"truststore-volume","readOnly":true}]` | Give Tomcat read-only access to the truststore built by the init container. |
| extraVolumes[0] | object | `{"configMap":{"name":"ad-root-ca"},"name":"ad-ca-volume"}` | Supply the internal AD root CA certificate from a ConfigMap. |
| extraVolumes[1] | object | `{"emptyDir":{},"name":"truststore-volume"}` | Share the generated truststore between the init container and Tomcat for the life of the pod. |
| guacamole.contextPath | string | `"ROOT"` | Serve Guacamole at the root of its hostname. |
| guacamole.extraEnv[0] | object | `{"name":"JAVA_TOOL_OPTIONS","value":"-Djavax.net.ssl.trustStore=/etc/ssl/certs/java/custom-cacerts -Djavax.net.ssl.trustStorePassword=changeit"}` | Use the generated Java truststore so Guacamole can verify the domain controller's LDAPS certificate. |
| guacamole.extraEnv[10] | object | `{"name":"LDAP_USER_SEARCH_FILTER","value":"(objectClass=user)"}` | Restrict the user search to AD objects that match the user object class. |
| guacamole.extraEnv[11] | object | `{"name":"LDAP_GROUP_BASE_DN","value":"OU=Security Groups,OU=LambertLab,DC=ad,DC=lambertlab,DC=us"}` | Look up group memberships under the LambertLab Security Groups OU. |
| guacamole.extraEnv[12] | object | `{"name":"LDAP_GROUP_SEARCH_FILTER","value":"(objectClass=group)"}` | Restrict group searches to AD group objects. |
| guacamole.extraEnv[13] | object | `{"name":"LDAP_GROUP_NAME_ATTRIBUTE","value":"cn"}` | Identify LDAP groups by common name, matching the names used by OIDC group mapping. |
| guacamole.extraEnv[14] | object | `{"name":"LDAP_GROUP_MEMBER_ATTRIBUTE","value":"member"}` | Read group membership from the AD group's member attribute. |
| guacamole.extraEnv[15] | object | `{"name":"LDAP_DEREFERENCE_ALIASES","value":"never"}` | Leave aliases unresolved during LDAP searches. |
| guacamole.extraEnv[16] | object | `{"name":"LDAP_MAX_SEARCH_RESULTS","value":"100"}` | Fail LDAP searches that return more than 100 results. |
| guacamole.extraEnv[1] | object | `{"name":"EXTENSION_PRIORITY","value":"*,openid"}` | Evaluate the local database and LDAP authentication extensions before Entra OIDC. Preserve local database sign-in as a recovery path. |
| guacamole.extraEnv[2] | object | `{"name":"BAN_ENABLED","value":"false"}` | Disable Guacamole's IP-based login ban to avoid blocking multiple users behind a shared proxy IP. |
| guacamole.extraEnv[3] | object | `{"name":"LDAP_HOSTNAME","value":"dc01.ad.lambertlab.us"}` | Connect to Active Directory by its DNS name so the hostname matches the LDAPS certificate. |
| guacamole.extraEnv[4] | object | `{"name":"LDAP_PORT","value":"636"}` | Connect to the domain controller on the LDAPS port. |
| guacamole.extraEnv[5] | object | `{"name":"LDAP_ENCRYPTION_METHOD","value":"ssl"}` | Establish TLS as soon as the LDAP connection opens. |
| guacamole.extraEnv[6] | object | `{"name":"LDAP_SEARCH_BIND_DN","value":"CN=svc_guacamole,OU=Service Accounts,OU=LambertLab,DC=ad,DC=lambertlab,DC=us"}` | Bind with the directory service account to resolve sign-in names to user distinguished names. |
| guacamole.extraEnv[7] | object | `{"name":"LDAP_SEARCH_BIND_PASSWORD","valueFrom":{"secretKeyRef":{"key":"bind-password","name":"guacamole-ldap-auth"}}}` | Read the LDAP search account password from a Kubernetes Secret. |
| guacamole.extraEnv[8] | object | `{"name":"LDAP_USER_BASE_DN","value":"OU=Users,OU=LambertLab,DC=ad,DC=lambertlab,DC=us"}` | Search the LambertLab Users OU for accounts. |
| guacamole.extraEnv[9] | object | `{"name":"LDAP_USERNAME_ATTRIBUTE","value":"userPrincipalName"}` | Use the AD user principal name so LDAP and Entra sign-ins map to the same Guacamole username. |
| guacd.resources.limits.cpu | string | `"2000m"` | Cap guacd at two CPUs. |
| guacd.resources.limits.memory | string | `"1024Mi"` | Cap guacd at 1024 MiB of memory. |
| guacd.resources.requests.cpu | string | `"100m"` | Request one tenth of a CPU for guacd. |
| guacd.resources.requests.memory | string | `"128Mi"` | Request 128 MiB of memory for guacd. |
| guacd.securityContext.readOnlyRootFilesystem | bool | `false` | Keep the guacd root filesystem writable for FreeRDP Network Level Authentication negotiation. |
| ingress.annotations."traefik.ingress.kubernetes.io/router.entrypoints" | string | `"web,websecure"` | Attach the route to Traefik's HTTP and HTTPS entrypoints. |
| ingress.annotations."traefik.ingress.kubernetes.io/router.middlewares" | string | `"default-https-redirect@kubernetescrd,default-admin-only-access@kubernetescrd"` | Apply the shared HTTPS redirect and admin access middlewares. |
| ingress.enabled | bool | `true` | Create the Ingress that serves the Guacamole web UI. |
| ingress.hosts | list | `[{"host":"guacamole.lambertlab.us","paths":[{"path":"/","pathType":"Prefix"}]}]` | Route the Guacamole hostname and all paths under / to the web service. |
| ingress.ingressClassName | string | `"traefik"` | Serve the Guacamole Ingress through Traefik. |
| initDb.enabled | bool | `false` | Skip the schema initialization job because the existing database is already bootstrapped. |
| networkPolicy.enabled | bool | `false` | Use the centrally managed policy in kubernetes/network-policies/guacamole-default-deny.yaml. |
| nodeSelector | object | `{"kubernetes.io/hostname":"workstation"}` | Pin Guacamole and guacd to the workstation node where the target KubeVirt VMs run. |
| oidc.allowedClockSkew | int | `30` | Allow 30 seconds of clock skew when validating token timestamps. |
| oidc.authorizationEndpoint | string | `"https://login.microsoftonline.com/c8e5d5f1-237a-45a1-a913-5908b6042e39/oauth2/v2.0/authorize"` | Send browser sign-in requests to the Entra authorization endpoint. |
| oidc.clientId | string | `"5c6ae6d9-02f1-4eab-88cf-017f6f9fbc7a"` | Use the client ID of the Guacamole application registered in Entra. |
| oidc.enabled | bool | `true` | Enable Microsoft Entra single sign-on through OpenID Connect. |
| oidc.groupsClaim | string | `"groups"` | Use the groups claim to map Entra group membership to Guacamole permissions. |
| oidc.issuer | string | `"https://login.microsoftonline.com/c8e5d5f1-237a-45a1-a913-5908b6042e39/v2.0"` | Require ID tokens issued by the configured Entra tenant. |
| oidc.jwksEndpoint | string | `"https://login.microsoftonline.com/c8e5d5f1-237a-45a1-a913-5908b6042e39/discovery/v2.0/keys"` | Retrieve Entra's public signing keys to verify ID token signatures. |
| oidc.maxTokenValidity | int | `300` | Limit OpenID token validity to 300 minutes in Guacamole. |
| oidc.redirectUri | string | `"https://guacamole.lambertlab.us/"` | Return the browser to Guacamole's external URL after Entra sign-in. |
| oidc.scope | string | `"openid email profile"` | Request OpenID identity, email, and profile claims. |
| oidc.usernameClaim | string | `"preferred_username"` | Use the preferred_username claim as the Guacamole username. |
| podAnnotations."k8s.v1.cni.cncf.io/networks" | string | `"vms/ovn-ad-vpc"` | Attach Guacamole to the Kube-OVN Layer 2 AD network through Multus for domain controller access. |
| postgresql.auth.database | string | `"guacamole_db"` | Use the configured PostgreSQL database for Guacamole. |
| postgresql.auth.existingSecret | string | `"guacamole-postgresql-auth"` | Load PostgreSQL credentials from the existing Kubernetes Secret. |
| postgresql.auth.username | string | `"guacamole_user"` | Connect using Guacamole's PostgreSQL application account. |
| postgresql.enabled | bool | `true` | Deploy the bundled PostgreSQL instance for Guacamole. |
| postgresql.nodeSelector | object | `{"kubernetes.io/hostname":"workstation"}` | Pin Guacamole PostgreSQL to the workstation node alongside the Guacamole deployment. |
| postgresql.standalone.persistence.enabled | bool | `true` | Persist PostgreSQL data across pod replacements. |
| postgresql.standalone.persistence.size | string | `"6Gi"` | Request 6 GiB for the PostgreSQL data volume. |
| postgresql.standalone.persistence.storageClass | string | `"longhorn-retain"` | Use the Longhorn storage class with the Retain reclaim policy. |
| postgresql.standalone.resources.limits.cpu | string | `"500m"` | Cap PostgreSQL at half a CPU. |
| postgresql.standalone.resources.limits.memory | string | `"512Mi"` | Cap PostgreSQL at 512 MiB of memory. |
| postgresql.standalone.resources.requests.cpu | string | `"50m"` | Request 50 millicores for PostgreSQL. |
| postgresql.standalone.resources.requests.memory | string | `"128Mi"` | Request 128 MiB of memory for PostgreSQL. |
| proxy.allowedIpsRegex | string | `".*"` | Accept forwarded headers from any proxy source IP, including changing pod IPs. |
| proxy.enabled | bool | `true` | Enable Tomcat's RemoteIpValve to preserve the original client IP and request scheme behind Traefik. |
| proxy.ipHeader | string | `"X-Forwarded-For"` | Read the original client address from Traefik's X-Forwarded-For header. |
| proxy.protocolHeader | string | `"X-Forwarded-Proto"` | Read the original HTTP or HTTPS scheme from Traefik's X-Forwarded-Proto header. |
| resources.limits.cpu | string | `"1000m"` | Cap the Guacamole web container at one CPU. |
| resources.limits.memory | string | `"1024Mi"` | Cap the Guacamole web container at 1024 MiB of memory. |
| resources.requests.cpu | string | `"100m"` | Request one tenth of a CPU for the Guacamole web container. |
| resources.requests.memory | string | `"512Mi"` | Request 512 MiB of memory for the Guacamole web container. |
