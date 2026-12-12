# traefik Helm overrides

Settings supplied by LambertLab in [values.yaml](values.yaml).

| Key | Type | Our value | Description |
|-----|------|---------|-------------|
| deployment.kind | string | `"DaemonSet"` | Run a Traefik pod on each eligible node so ingress is available on its host ports. |
| ingressClass.enabled | bool | `true` | Create the Traefik IngressClass. |
| ingressClass.isDefaultClass | bool | `true` | Make Traefik the default class for new Ingress resources without an explicit class. |
| ports.web.expose.default | bool | `true` | Include the HTTP entrypoint in the default Traefik Service. |
| ports.web.exposedPort | int | `80` | Publish HTTP on port 80 of the Kubernetes Service. |
| ports.web.hostPort | int | `80` | Accept HTTP on port 80 of each node running Traefik. |
| ports.web.http.redirections.entryPoint.permanent | bool | `true` | Send a permanent redirect for HTTP requests. |
| ports.web.http.redirections.entryPoint.scheme | string | `"https"` | Use HTTPS in the redirect URL. |
| ports.web.http.redirections.entryPoint.to | string | `"websecure"` | Redirect HTTP requests to the websecure entrypoint. |
| ports.web.port | int | `8000` | Listen for HTTP on port 8000 inside the Traefik pod. |
| ports.websecure.expose.default | bool | `true` | Include the HTTPS entrypoint in the default Traefik Service. |
| ports.websecure.exposedPort | int | `443` | Publish HTTPS on port 443 of the Kubernetes Service. |
| ports.websecure.hostPort | int | `443` | Accept HTTPS on port 443 of each node running Traefik. |
| ports.websecure.http.tls.enabled | bool | `true` | Enable TLS by default for HTTP routers on websecure. |
| ports.websecure.port | int | `8443` | Listen for HTTPS on port 8443 inside the Traefik pod. |
| providers.kubernetesCRD.allowCrossNamespace | bool | `true` | Let Traefik routes reference resources such as shared middlewares in other namespaces. |
| providers.kubernetesCRD.allowExternalNameServices | bool | `true` | Allow Traefik custom-resource routes to use Kubernetes ExternalName Services as backends. |
| providers.kubernetesCRD.enabled | bool | `true` | Watch Traefik custom resources, including IngressRoute and Middleware. |
| providers.kubernetesIngress.allowExternalNameServices | bool | `true` | Allow standard Ingress routes to use Kubernetes ExternalName Services as backends. |
| providers.kubernetesIngress.enabled | bool | `true` | Watch standard Kubernetes Ingress resources. |
| providers.kubernetesIngress.ingressEndpoint.hostname | string | `"traefik.kube-system.svc.cluster.local"` | Report Traefik's internal Service DNS name in Ingress status. |
| providers.kubernetesIngress.publishedService.enabled | bool | `false` | Skip copying the Traefik Service address into Ingress status. |
| service.enabled | bool | `true` | Create a Kubernetes Service for internal access to Traefik. |
| service.spec.type | string | `"ClusterIP"` | Give Traefik an internal Service address alongside direct access via host ports. |
| updateStrategy.rollingUpdate.maxSurge | int | `0` | Replace each pod before starting its successor to avoid binding the same host ports twice. |
| updateStrategy.rollingUpdate.maxUnavailable | int | `1` | Allow one DaemonSet pod to be unavailable during a rolling update. |
| updateStrategy.type | string | `"RollingUpdate"` | Replace Traefik pods incrementally during updates. |
