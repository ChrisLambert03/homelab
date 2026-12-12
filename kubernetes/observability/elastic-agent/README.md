# elastic-agent Helm overrides

Settings supplied by LambertLab in [values.yaml](values.yaml).

| Key | Type | Our value | Description |
|-----|------|---------|-------------|
| agent.fleet.enabled | bool | `true` | Enroll Elastic Agent in Fleet and receive agent policy from Fleet Server. |
| agent.fleet.insecure | bool | `true` | Allow HTTPS to Fleet Server without verifying its certificate. |
| agent.fleet.preset | string | `"perNode"` | Deploy Fleet-managed agents as a per-node DaemonSet. |
| agent.fleet.tokenFromSecret.key | string | `"token"` | Read the enrollment token from this key in the Secret. |
| agent.fleet.tokenFromSecret.name | string | `"elastic-agent-token"` | Reference the Kubernetes Secret that holds the Fleet enrollment token. |
| agent.fleet.url | string | `"https://fleet.lambertlab.us"` | Use the Fleet Server URL published through the lab ingress. |
| agent.image.tag | string | `"9.5.7"` | Pin the Elastic Agent container image to version 9.5.7. |
| agent.presets.perNode.extraVolumeMounts[0] | object | `{"mountPath":"/etc/machine-id","name":"etc-mid","readOnly":true}` | Mount the node's machine ID read-only where the agent reads host.id, replacing the shared image ID. |
| agent.presets.perNode.extraVolumeMounts[1] | object | `{"mountPath":"/etc/os-release","name":"os-release","readOnly":true}` | Mount release data read-only at /etc/os-release so OS metadata describes the host. |
| agent.presets.perNode.extraVolumeMounts[2] | object | `{"mountPath":"/sys/firmware/dmi/tables","name":"dmi-tables","readOnly":true}` | Mount the node's DMI tables read-only. |
| agent.presets.perNode.extraVolumeMounts[3] | object | `{"mountPath":"/var/lib/dpkg","name":"dpkg-db","readOnly":true}` | Mount the node's dpkg database read-only. |
| agent.presets.perNode.extraVolumeMounts[4] | object | `{"mountPath":"/var/run/docker.sock","name":"docker-sock","readOnly":true}` | Mount the Docker socket with a read-only filesystem mount. The socket still carries Docker API permissions granted by the host. |
| agent.presets.perNode.extraVolumes[0] | object | `{"hostPath":{"path":"/etc/machine-id","type":"File"},"name":"etc-mid"}` | Provide the node's machine ID so Elastic Entity Store can distinguish hosts by host.id. |
| agent.presets.perNode.extraVolumes[1] | object | `{"hostPath":{"path":"/usr/lib/os-release","type":"File"},"name":"os-release"}` | Use the real OS release file because /etc/os-release is a symlink on Ubuntu hosts. |
| agent.presets.perNode.extraVolumes[2] | object | `{"hostPath":{"path":"/sys/firmware/dmi/tables","type":"Directory"},"name":"dmi-tables"}` | Provide the raw SMBIOS tables that Osquery's system_info reads for hardware vendor and model. |
| agent.presets.perNode.extraVolumes[3] | object | `{"hostPath":{"path":"/var/lib/dpkg","type":"Directory"},"name":"dpkg-db"}` | Provide the host's dpkg database so Osquery's deb_packages reports packages installed on the node. |
| agent.presets.perNode.extraVolumes[4] | object | `{"hostPath":{"path":"/var/run/docker.sock","type":"Socket"},"name":"docker-sock"}` | Provide the host Docker socket for the Fleet Docker integration's logs and metrics. |
| agent.presets.perNode.hostPID | bool | `true` | Share the host PID namespace so Osquery can match listening ports to the node processes that own them. |
| agent.presets.perNode.resources.limits.memory | string | `"2000Mi"` | Cap memory use at 2000 MiB per agent pod. |
| agent.presets.perNode.resources.requests.cpu | string | `"100m"` | Request one tenth of a CPU for scheduling each agent pod. |
| agent.presets.perNode.resources.requests.memory | string | `"400Mi"` | Request 400 MiB of memory for scheduling each agent pod. |
| agent.presets.perNode.securityContext.privileged | bool | `true` | Run the agent in privileged mode so Osquery can read the host's SMBIOS tables for hardware inventory. |
| system.enabled | bool | `true` | Enable the chart's System integration for standalone configuration. Fleet policy determines the active integrations for enrolled agents. |
