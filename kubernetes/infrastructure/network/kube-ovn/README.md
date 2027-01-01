# kube-ovn Helm overrides

Settings supplied by LambertLab in [values.yaml](values.yaml).

| Key | Type | Our value | Description |
|-----|------|---------|-------------|
| agent.gatewayNetfilterMode | string | `"iptables"` | Set the gateway netfilter backend explicitly to avoid probing localhost:10249/proxyMode while Cilium replaces kube-proxy. |
| cni.configPriority | string | `"10"` | Use the 10 prefix so the Kube-OVN configuration sorts after Cilium's 05 configuration. |
| cni.nonPrimaryCNI | bool | `true` | Run Kube-OVN as a secondary CNI through Multus while Cilium remains the primary CNI. |
| masterNodes | list | `["10.0.0.12","10.0.0.13","10.0.0.15"]` | List all three OVN central node IPs for Raft clustering. Argo CD renders the chart without Helm's live node lookup, so the addresses are supplied explicitly. |
| masterNodesLabels | object | `{"kube-ovn/role":"master","node-role.kubernetes.io/control-plane":""}` | Match the Kube-OVN master label and the standard kubeadm control-plane label. |
| networking.join.cidr.v4 | string | `"172.18.0.0/16"` | Keep the internal IPv4 join subnet outside Tailscale's 100.64.0.0/10 range. |
