# cilium Helm overrides

Settings supplied by LambertLab in [values.yaml](values.yaml).

| Key | Type | Our value | Description |
|-----|------|---------|-------------|
| cni.exclusive | bool | `false` | Leave non-Cilium CNI configuration files in place so Multus can delegate primary networking to Cilium. |
| hubble.relay.enabled | bool | `true` | Aggregate network flows from Hubble agents across the cluster. |
| hubble.tls.auto.method | string | `"cronJob"` | Generate and renew Hubble certificates with the chart's certgen CronJob. |
| hubble.ui.enabled | bool | `true` | Deploy the Hubble web UI for flow inspection and the service map. |
| hubble.ui.ingress.annotations."traefik.ingress.kubernetes.io/router.entrypoints" | string | `"web,websecure"` | Attach the Hubble route to Traefik's HTTP and HTTPS entrypoints. |
| hubble.ui.ingress.annotations."traefik.ingress.kubernetes.io/router.middlewares" | string | `"default-https-redirect@kubernetescrd,default-admin-only-access@kubernetescrd"` | Apply the shared HTTPS redirect and admin access middlewares. |
| hubble.ui.ingress.className | string | `"traefik"` | Have Traefik serve the Hubble Ingress. |
| hubble.ui.ingress.enabled | bool | `true` | Create an Ingress for the Hubble web UI. |
| hubble.ui.ingress.hosts | list | `["hubble.lambertlab.us"]` | Serve the Hubble web UI at the configured hostname. |
| ipam.mode | string | `"kubernetes"` | Allocate pod IPs from the per-node PodCIDRs assigned by Kubernetes. |
| k8s.requireIPv4PodCIDR | bool | `true` | Wait for Kubernetes to assign the node's IPv4 PodCIDR before Cilium initializes pod IP allocation. |
| k8sServiceHost | string | `"10.0.0.201"` | Bootstrap Cilium against the control-plane virtual IP before service routing is available. |
| k8sServicePort | int | `6443` | Connect to the Kubernetes API over its secure port on the control-plane endpoint. |
| kubeProxyReplacement | bool | `true` | Use Cilium's eBPF datapath for Kubernetes Service handling in place of kube-proxy. |
| l2announcements.enabled | bool | `true` | Announce eligible Service IPs on the local network according to Cilium L2 announcement policies. |
