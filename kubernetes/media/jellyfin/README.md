# jellyfin Helm overrides

Settings supplied by LambertLab in [values.yaml](values.yaml).

| Key | Type | Our value | Description |
|-----|------|---------|-------------|
| deploymentStrategy.type | string | `"Recreate"` | Stop the old Jellyfin pod before starting its replacement. |
| image.pullPolicy | string | `"Always"` | Resolve the configured image tag with the registry each time the container starts. |
| image.repository | string | `"lscr.io/linuxserver/jellyfin"` | Use the LinuxServer.io Jellyfin container image. |
| image.tag | string | `"latest"` | Follow the current LinuxServer.io release through its latest tag. |
| jellyfin.env | list | `[{"name":"PUID","value":"1000"},{"name":"PGID","value":"1000"},{"name":"TZ","value":"America/New_York"},{"name":"NVIDIA_DRIVER_CAPABILITIES","value":"all"},{"name":"JELLYFIN_PublishedServerUrl","value":"https://jellyfin.lambertlab.us"},{"name":"JELLYFIN_OIDC_SECRET","valueFrom":{"secretKeyRef":{"key":"client-secret","name":"jellyfin-oidc-auth"}}}]` | Set the LinuxServer.io process UID and GID and the container time zone. Request all NVIDIA driver capabilities, including video for NVENC/NVDEC hardware transcoding. Advertise the public URL for discovery and load the OIDC client secret from Kubernetes. |
| nodeSelector | object | `{"kubernetes.io/hostname":"workstation"}` | Pin Jellyfin to the workstation node that provides its NVIDIA GPU and local storage. |
| persistence.cache.enabled | bool | `true` | Mount a separate volume for Jellyfin's cache. |
| persistence.cache.hostPath | string | `"/home/chris/services/k3s-jellyfin/cache"` | Use the workstation's existing Jellyfin cache directory. |
| persistence.cache.type | string | `"hostPath"` | Store the cache in a directory on the node. |
| persistence.config.enabled | bool | `true` | Mount persistent storage for Jellyfin configuration and application data. |
| persistence.config.existingClaim | string | `"jellyfin-config-pvc"` | Use the existing PVC backed by the workstation's Jellyfin config directory. |
| persistence.media.enabled | bool | `true` | Mount the shared media library in Jellyfin. |
| persistence.media.existingClaim | string | `"nas-media-pvc"` | Use the existing NFS-backed claim shared with Sonarr and Radarr. |
| persistence.media.readOnly | bool | `false` | Keep the shared media mount writable. |
| resources.limits."nvidia.com/gpu" | int | `1` | Allocate one NVIDIA GPU to Jellyfin for hardware transcoding. |
