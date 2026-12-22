# Architecture DevSecOps réellement implémentée

> Les chaînes **GitHub Actions** et **Jenkins** fonctionnent actuellement en parallèle sur le même dépôt Git (`riham-security`). Elles ne sont pas encore couplées séquentiellement par API.

```mermaid
flowchart TD
    DEV["Développeuses (Git / GitHub)\nBranche: riham-security"] --> GHA["GitHub Actions (devsecops-ci.yml)\n9 jobs parallèles + Security Gate"]
    DEV --> JENK["Jenkins (localhost:8080)\nPoll SCM (H/2 * * * *)"]

    subgraph GHA_BOX["GitHub Actions (ubuntu-latest)"]
        SV["1. Source verification"] --> GL["2. Gitleaks\n(dir + git, fingerprints only)"]
        SV --> NPM["3. npm audit\n(--package-lock-only)"]
        SV --> SG["4. Semgrep\n(p/security-audit)"]
        SV --> NJ["5. Njsscan\n(JS + templates)"]
        SV --> HL["6. Hadolint\n(Dockerfile + Dockerfile.devsecops)"]
        SV --> TFS["7. Trivy Filesystem\n(HIGH, CRITICAL)"]
        SV --> TCFG["8. Trivy Config\n(k8s, terraform, Dockerfiles)"]
        GL --> GATE["9. Security Gate (Python)\n11 tests unitaires + baseline"]
        NPM --> GATE
        SG --> GATE
    end

    GHA --> GHA_ART["GitHub Actions Artifacts\n(JSON + Logs + Step Summary)"]

    subgraph JENK_BOX["Jenkins Agent Windows (windows-podman)"]
        CHK["Checkout SCM\n(retry 3, timeout 5m)"] --> BLD["Build image personnalisée\nDockerfile.devsecops (UID 65532)"]
        BLD --> TIMG["Trivy Image\n(HIGH, CRITICAL -> JSON)"]
        BLD --> NWM["Newman API Tests\n(localhost:3100 -> JUnit XML)"]
        BLD --> ZAP["OWASP ZAP Baseline\n(réseau interne Podman -> HTML/JSON)"]
        BLD --> NUC["Nuclei DAST\n(réseau interne Podman -> JSONL)"]
    end

    JENK --> CHK
    TIMG --> J_ART["Jenkins Artifacts + JUnit"]
    NWM --> J_ART
    ZAP --> J_ART
    NUC --> J_ART
    JENK --> DISC["Notification Discord\n(credential discord-webhook)"]

    subgraph K8S_BOX["Cible Kubernetes locale (préparée, outils kind/terraform à installer)"]
        TF["Terraform (terraform-kind/)\n+ scripts/deploy.ps1"] --> KNS["Kind (provider Podman)\nNamespace: juice-shop"]
        KNS --> SVC["Service ClusterIP: juice-shop:80\nport-forward 127.0.0.1:3202:80"]
        SVC --> PROM["Prometheus\n/metrics"]
        PROM --> GRAF["Grafana\n(Instance Status, RSS Memory, HTTP Rate)"]
    end
```

## Points de sécurité de l'architecture
- **Exposition locale uniquement** : `127.0.0.1:8080` (Jenkins), `127.0.0.1:3000` (image officielle), `127.0.0.1:3200` (v1), `127.0.0.1:3201` (v2), `127.0.0.1:3100` (Newman CI), `127.0.0.1:3202` (Kubernetes).
- **Réseaux Podman internes isolés (`--internal`)** pour OWASP ZAP et Nuclei.
- **Image distroless non-root** (`USER 65532`) pour l'exécution runtime de Juice Shop.
- **Secrets protégés** : `gitleaks --redact=100` (fingerprints uniquement transmis au Security Gate), credential Jenkins `discord-webhook` masqué (`set +x` et sortie redirigée).
