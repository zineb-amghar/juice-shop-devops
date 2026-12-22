# Architecture DevSecOps réellement implémentée

> **Chaîne complète opérationnelle** : GitHub Actions (9 jobs + Security Gate), Jenkins couplé au Security Gate GHA sur le même SHA (`check-runs`), image durcie `devsecops-v2` (non-root `65532`), déploiement Kubernetes/Kind/Terraform isolé sur une seconde VM Podman rootful (`podman-k8s`), et double supervision réelle Prometheus + Grafana (in-cluster Kubernetes **et** secours Podman local).

```mermaid
flowchart TD
    DEV["Développeuses (Git / GitHub)\nBranche: riham-security"] --> GHA["GitHub Actions (devsecops-ci.yml)\n9 jobs + Security Gate"]
    DEV --> JENK["Jenkins (127.0.0.1:8080)\nVM podman-machine-default (rootless)"]

    subgraph GHA_BOX["GitHub Actions (ubuntu-latest)"]
        SV["1. Source verification"] --> GL["2. Gitleaks (fingerprints only)"]
        SV --> NPM["3. npm audit (--package-lock-only)"]
        SV --> SG["4. Semgrep (p/security-audit)"]
        SV --> NJ["5. Njsscan (JS + templates)"]
        SV --> HL["6. Hadolint (Dockerfile + devsecops)"]
        SV --> TFS["7. Trivy Filesystem (HIGH, CRITICAL)"]
        SV --> TCFG["8. Trivy Config (k8s, tf, Dockerfiles)"]
        GL --> GATE["9. Security Gate (Python)\n12 tests unitaires + baseline"]
        NPM --> GATE
        SG --> GATE
    end

    GHA --> GHA_ART["GitHub Actions Artifacts\n(JSON + Logs + Step Summary)"]

    subgraph JENK_BOX["Jenkins Agent Windows (windows-podman)"]
        CHK["Checkout SCM (retry 3, timeout 5m)"] --> GCHK["Verification Security Gate GHA\ncheck-gha-security-gate.ps1 (même SHA)"]
        GCHK --> BLD["Build image personnalisée\nDockerfile.devsecops (UID 65532)"]
        BLD --> TIMG["Trivy Image (HIGH, CRITICAL)"]
        BLD --> NWM["Newman API Tests (127.0.0.1:3100)"]
        BLD --> ZAP["OWASP ZAP Baseline (--internal)"]
        BLD --> NUC["Nuclei DAST (--internal)"]
        TIMG --> PROMO["Decision de promotion\n(bloque si Gate != SUCCESS)"]
        NWM --> PROMO
        ZAP --> PROMO
        NUC --> PROMO
    end

    GATE -. "API REST /commits/{sha}/check-runs" .-> GCHK
    JENK --> CHK
    TIMG --> J_ART["Jenkins Artifacts + JUnit"]
    NWM --> J_ART
    ZAP --> J_ART
    NUC --> J_ART
    GCHK --> J_ART
    PROMO --> DISC["Notification Discord\n(credential discord-webhook)"]

    subgraph K8S_BOX["Kubernetes / Kind (VM isolée podman-k8s, rootful, 2 vCPU, 3 GiB RAM)"]
        TF["Terraform v1.17.3 (terraform-kind/)\n3 added, 0 changed, 0 destroyed"] --> KNS["Kind v0.33.0 (kind-juice)\nNode Ready (v1.37.0)"]
        KNS --> JSK["Namespace juice-shop\nDeployment devsecops-v2 (1/1)\nSvc ClusterIP :80 -> 127.0.0.1:3202"]
        JSK --> PROM_K["Namespace monitoring\nPrometheus v3.2.1 (1/1, UP)\n127.0.0.1:9091"]
        PROM_K --> GRAF_K["Grafana OSS 11.5.2 (1/1)\n127.0.0.1:3003 (3 panels réels)"]
    end

    subgraph MON_BOX["Monitoring local de secours (VM podman-machine-default, monitoring-net)"]
        JSM["juice-shop-mon (devsecops-v2)\ninterne uniquement, sans port hôte"] --> PROM["Prometheus v3.2.1\n127.0.0.1:9090 (target UP)"]
        PROM --> GRAF["Grafana OSS 11.5.2\n127.0.0.1:3001 (3 panels réels)"]
    end
```

## Points de sécurité de l'architecture
- **Exposition strictement locale (`127.0.0.1`)** :
  - `8080` Jenkins | `3000` Juice Shop officiel | `3200` v1 | `3201` v2 | `3100` Newman CI
  - `9090` Prometheus Podman | `3001` Grafana Podman
  - `3202` Juice Shop K8s | `9091` Prometheus K8s | `3003` Grafana K8s
- **Isolation stricte des VMs Podman** : Jenkins et tous les conteneurs/volumes existants restent sur `podman-machine-default` (rootless, `Default=true`) ; Kind/Kubernetes tourne sur `podman-k8s` (`podman-k8s-root`, `Default=false`).
- **Réseaux isolés** : `--internal` pour ZAP et Nuclei ; `monitoring-net` pour `juice-shop-mon` (aucun port hôte).
- **Image distroless non-root** (`USER 65532`, `allowPrivilegeEscalation: false`, `runAsNonRoot: true`).
- **Protection des secrets** : `gitleaks --redact=100`, `discord-webhook` masqué (`set +x`), aucun token GitHub requis en lecture.
