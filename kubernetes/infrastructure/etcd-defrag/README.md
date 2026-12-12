# etcd-defrag Helm overrides

Settings supplied by LambertLab in [values.yaml](values.yaml).

| Key | Type | Our value | Description |
|-----|------|---------|-------------|
| defrag.config.clusterWide | bool | `true` | Discover all etcd members and defragment them sequentially. |
| defrag.config.endpoints | list | `["https://127.0.0.1:2379"]` | Start member discovery from the local etcd listener. |
| defrag.config.insecureSkipTlsVerify | bool | `false` | Verify the etcd server certificate. |
| defrag.config.insecureTransport | bool | `false` | Require TLS for the etcd connection. |
| defrag.config.pki.hostAccess.caFilePath | string | `"/etc/kubernetes/pki/etcd/ca.crt"` | Host path to the CA certificate used to verify etcd. |
| defrag.config.pki.hostAccess.certFilePath | string | `"/etc/kubernetes/pki/etcd/server.crt"` | Host path to the certificate that etcdctl presents to etcd. |
| defrag.config.pki.hostAccess.enabled | bool | `true` | Mount the etcd certificate files from the control-plane host. |
| defrag.config.pki.hostAccess.keyFilePath | string | `"/etc/kubernetes/pki/etcd/server.key"` | Host path to the private key that matches the presented certificate. |
| defrag.config.writeOut | string | `"table"` | Use table output for etcdctl commands that support it. |
| defrag.cronjob.concurrencyPolicy | string | `"Forbid"` | Skip a scheduled run while the previous run is active. |
| defrag.cronjob.failedJobsHistoryLimit | string | `"1"` | Retain the most recent failed Job. |
| defrag.cronjob.schedule | string | `"0 */12 * * *"` | Run at 00:00 and 12:00 in the CronJob controller's time zone. The 12-hour interval keeps the etcd database from growing too large between runs. |
| defrag.cronjob.successfulJobsHistoryLimit | string | `"3"` | Retain the three most recent successful Jobs. |
| defrag.enabled | bool | `true` | Create the defrag CronJob. |
| hostNetwork | bool | `true` | Use the node network to reach the local etcd listener at 127.0.0.1:2379. |
| nodeSelector | object | `{"node-role.kubernetes.io/control-plane":""}` | Schedule on nodes labeled as control-plane nodes. |
| podSecurityContext.fsGroup | int | `0` | Set root as the pod's supplemental filesystem group. |
| podSecurityContext.runAsGroup | int | `0` | Run with root as the primary group. |
| podSecurityContext.runAsUser | int | `0` | Run as UID 0 so etcdctl can read the root-owned certificate files. |
| tolerations | list | `[{"effect":"NoSchedule","key":"node-role.kubernetes.io/control-plane","operator":"Exists"}]` | Allow scheduling on control-plane nodes with the NoSchedule taint. |
