# Apache Guacamole Clientless Access Gateway

**Apache Guacamole** serves as **LambertLab**'s zero-client HTML5 remote access bastion, delivering browser-based RDP and SSH connectivity to isolated virtual machines without exposing RDP ports or requiring local VPN clients.

---

## 🥑 Authentication & Protocol Flow

```mermaid
sequenceDiagram
    autonumber
    actor User as Engineer / Browser
    participant Traefik as Traefik Edge Ingress (:443)
    participant Tomcat as Guacamole Web Tier
    participant Entra as Microsoft Entra ID (OIDC)
    participant DB as PostgreSQL (Longhorn)
    participant DC as Active Directory (:636 LDAPS)
    participant guacd as guacd Proxy Daemon
    participant VM as Virtual Machine (:3389 RDP)

    User->>Traefik: HTTPS Request (guacamole.lambertlab.us)
    Traefik->>Tomcat: Proxy Request (IP Preserved)
    Tomcat->>Entra: OIDC SSO Redirect
    User->>Entra: MFA & Cloud Authentication
    Entra-->>Tomcat: Verified Identity Token
    Tomcat->>DB: Check Break-Glass Permissions
    Tomcat->>DC: LDAPS Group Lookup (:636)
    DC-->>Tomcat: Directory Roles & Entitlements
    Tomcat->>guacd: Internal Guacamole Tunnel
    guacd->>VM: Native RDP over Geneve L2 VPC
    VM-->>guacd: Encrypted Display & Input Frames
    guacd-->>Tomcat: Encoded WebSocket Stream
    Tomcat-->>User: Clientless HTML5 Desktop Session
```

---

## 🔧 Key Engineering Highlights

### 1. Zero-Custom-Image Internal PKI Trust (InitContainer)
Rather than maintaining custom container builds just to trust the internal Active Directory Certificate Authority (`lambertlab-DC01-CA`), an ephemeral `initContainer` dynamically merges the internal root CA into the upstream JVM truststore (`cacerts`) at pod startup—enabling strict **LDAPS (`:636`)** TLS hostname verification natively over CoreDNS.

### 2. Dual-Directory Auth Chaining & Break-Glass Safety
Guacamole chains three authentication backends with ordered precedence:
1. **Microsoft Entra ID (OIDC):** Enforces Web SSO + MFA for day-to-day interactive engineering access.
2. **Active Directory LDAPS:** Maps domain security group memberships directly to host connection entitlements.
3. **PostgreSQL Local Fallback:** Preserves emergency local administrator recovery if cloud OIDC is unreachable.

### 3. Direct Geneve L2 Connectivity via Multus CNI
Standard pods route egress through overlay NAT; instead, Guacamole attaches a dual-homed Multus interface (`net1`) straight into the **Kube-OVN `ovn-ad-vpc`** subnet (`10.10.0.0/24`). RDP and LDAPS traffic traverse the software-defined L2 fabric with sub-millisecond latency and zero NAT translation.

### 4. Resource Isolation & Proxy Hardening
* **Compute Capping:** Explicitly bounds `guacd` thread/CPU limits (`2000m` cap) so multi-socket Xeon compute capacity remains protected for Elasticsearch SIEM ingestion and KubeVirt hypervisors.
* **Client IP Fidelity & NLA Support:** Configures upstream `X-Forwarded-For` proxy trust and ephemeral runtime directory writability so FreeRDP Network Level Authentication (NLA) and real client audit logging function cleanly behind Traefik.
