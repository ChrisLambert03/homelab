# nvidia-gpu-operator Helm overrides

Settings supplied by LambertLab in [values.yaml](values.yaml).

| Key | Type | Our value | Description |
|-----|------|---------|-------------|
| cdi.nriPluginEnabled | bool | `true` | Enable the NRI plugin for CDI GPU injection without the nvidia RuntimeClass. Workloads such as Jellyfin request nvidia.com/gpu through the device plugin. |
