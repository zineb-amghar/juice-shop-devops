# Architecture DevSecOps réellement implémentée

> **Couplage réel implémenté** : Jenkins interroge désormais l'API REST GitHub (`check-runs`) via `scripts/check-gha-security-gate.ps1` pour vérifier le statut exact du **Security Gate GitHub Actions** sur le **même commit SHA**. Les analyses locales isolées continuent de s'exécuter pour la démonstration, mais la stage finale `Decision de promotion` **bloque toute promotion/déploiement** si le Security Gate n'est pas `completed/success`.

```mermaid
flowchart TD
    DEV["Développeuses (Git / GitHub)\nBranche: riham-security"] --> GHA["GitHub Actions (devsecops-ci.yml)\n9 jobs + Security Gate"]
    DEV --> JENK["Jenkins (localhost:8080)\nPoll SCM (H/2 * * * *)"]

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

    subgraph MON_BOX["Monitoring local actif (réseau Podman monitoring-net)"]
        JSM["juice-shop-mon (devsecops-v2)\ninterne uniquement, sans port hôte"] --> PROM["Prometheus v3.2.1\n127.0.0.1:9090 (target UP)"]
        PROM --> GRAF["Grafana OSS 11.5.2\n127.0.0.1:3001 (3 panels vérifiés)"]
    end

    subgraph K8S_BOX["Kubernetes / Terraform (préparé, Kind bloqué sur VM rootless cgroupfs)"]
        TF["Terraform v1.17.3 (terraform-kind/)\nvalidate OK + scripts/deploy.ps1"] --> KNS["Kind v0.33.0 (provider Podman)\nNamespace: juice-shop"]
        KNS --> SVC["Service ClusterIP: juice-shop:80\nport-forward 127.0.0.1:3202:80"]
        SVC --> PROM_K["monitoring/k8s-monitoring.yaml\npromtool OK"]
    end
```

## Points de sécurité de l'architecture
- **Exposition strictement locale** : `127.0.0.1:8080` (Jenkins), `127.0.0.1:3000` (officielle), `127.0.0.1:3200` (v1), `127.0.0.1:3201` (v2), `127.0.0.1:3100` (Newman CI), `127.0.0.1:9090` (Prometheus), `127.0.0.1:3001` (Grafana), `127.0.0.1:3202` (réservé Kubernetes).
- **Réseaux isolés** : `--internal` pour OWASP ZAP et Nuclei ; `monitoring-net` pour `juice-shop-mon` (aucun port hôte exposé).
- **Image distroless non-root** (`USER 65532`).
- **Protection des secrets** : `gitleaks --redact=100` (fingerprints uniquement), `discord-webhook` masqué (`set +x`), aucun token GitHub requis en lecture sur ce dépôt public (et `GITHUB_TOKEN` optionnel lu uniquement depuis l'environnement sans log).
