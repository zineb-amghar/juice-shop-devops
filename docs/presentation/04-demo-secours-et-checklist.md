# Scénario de démonstration (5 à 10 minutes) et commandes

## 1. Commandes de démarrage rapide (avant de passer devant le professeur)
```powershell
# Vérifier Podman et les conteneurs actifs
podman ps --format "table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}"

# Vérifier les endpoints locaux (AUCUNE exposition publique)
Invoke-WebRequest -Uri "http://localhost:8080/login" -UseBasicParsing | Select-Object StatusCode
Invoke-WebRequest -Uri "http://127.0.0.1:3201/api/Products" -UseBasicParsing | Select-Object StatusCode
Invoke-WebRequest -Uri "http://127.0.0.1:9090/-/ready" -UseBasicParsing | Select-Object StatusCode
Invoke-WebRequest -Uri "http://127.0.0.1:3001/api/health" -UseBasicParsing | Select-Object StatusCode

# Vérifier les 11 tests unitaires du Security Gate
cd "C:\Users\MON PC\juice-shop-devops"
python -B security-gate-tests/test_security_gate.py
```

## 2. Déroulé minuté (7–8 minutes)
| Temps | Étape | Ce qu'il faut montrer | Message clé |
|---|---|---|---|
| **0:00 – 1:00** | Introduction & équipe | `01-synthese-et-equipe.md` + `02-architecture-et-outils.md` | 5 membres, périmètre définitif, vulnérabilités intentionnelles conservées |
| **1:00 – 2:30** | GitHub Actions & Security Gate | Onglet Actions du repo + exécution live `python -B security-gate-tests/test_security_gate.py` | 9 jobs automatisés, baseline `INITIAL_UNREVIEWED`, blocage des régressions |
| **2:30 – 4:00** | Image durcie `devsecops-v2` | `Dockerfile.devsecops` + `podman image inspect localhost/juice-shop:devsecops-v2` + scan Hadolint | Multi-stage distroless, utilisateur non-root `65532`, 1 seul warning Hadolint vs 11 |
| **4:00 – 6:00** | Jenkins & Discord | `http://localhost:8080` → Job `Juice-Shop-DevSecOps` (**Build #25 SUCCESS**, artefacts Trivy/Newman/ZAP/Nuclei, notification Discord) | Tout s'exécute sur l'image construite pour le commit (`ci-25-975883e02d02`), réseaux isolés `--internal` |
| **6:00 – 7:00** | Monitoring & K8s/Terraform | Grafana `http://127.0.0.1:3001` (dashboard live), Prometheus `http://127.0.0.1:9090/targets`, `terraform validate`, `scripts/deploy.ps1` | Métriques réelles vérifiées (`up=1`, RSS, `http_requests_count`) ; limite Kind rootless WSL2 expliquée honnêtement |
| **7:00 – 8:00** | Bilan & limites honnêtes | `03-resultats-et-comparatifs.md` | Occurrences vs uniques, blocage Kind `cgroupfs` rootless, découplage GHA/Jenkins |

## 3. Plan de secours (si Internet, Jenkins ou Kubernetes échoue)
- **Si Internet tombe** :
  - S'appuyer sur les conteneurs locaux déjà démarrés (`localhost:8080`, `127.0.0.1:3201`).
  - Montrer les rapports locaux déjà générés dans `C:\Users\MON PC\devsecops-reports\` et les tests unitaires hors ligne du Security Gate.
- **Si Jenkins est lent ou en échec** :
  - Ouvrir directement **Build #21 (SUCCESS)** et ses artefacts archivés (Trivy, Newman JUnit, ZAP HTML/JSON, Nuclei JSONL).
  - Montrer les rapports locaux `trivy-v2-image.json`, `zap-report.html`, `nuclei-report.jsonl`.
- **Si Kubernetes / Kind est bloqué (état actuel WSL2 rootless)** :
  - `kind v0.33.0` et `terraform v1.17.3` sont installés et `terraform validate` réussit sur `terraform-kind/`.
  - Expliquer honnêtement que `kind create cluster` est bloqué par la configuration Podman WSL2 rootless (`cgroup_manager="cgroupfs"` au lieu de `systemd` avec `Delegate=yes`), qu'il ne fallait pas modifier sans risque pour Jenkins et ses volumes.
  - Démontrer **Prometheus (`http://127.0.0.1:9090`) et Grafana (`http://127.0.0.1:3001`) en direct** sur le même conteneur `localhost/juice-shop:devsecops-v2` via le réseau Podman isolé `monitoring-net`.

## 4. Checklist des captures d'écran à préparer
- [ ] GitHub : graphe des branches des 5 membres et derniers commits `riham-security`.
- [ ] GitHub Actions : exécution des 9 jobs + résumé `GITHUB_STEP_SUMMARY` + artefacts.
- [ ] Terminal : sortie `python -B security-gate-tests/test_security_gate.py` (`Ran 11 tests ... OK`).
- [ ] Jenkins : vue d'ensemble du job `Juice-Shop-DevSecOps` + **Build #25 `SUCCESS`**.
- [ ] Jenkins : onglet **Test Result** (Newman 32/32) et **Artifacts** (Trivy 42/39 uniques, ZAP 3 alertes, Nuclei 12 info).
- [ ] Discord : notifications `SUCCESS` et `FAILURE` (avec URL webhook masquée).
- [ ] Podman Desktop : conteneurs locaux (`127.0.0.1`), image `localhost/juice-shop:devsecops-v2` (`02bc251a2c2d`, user `65532`).
- [ ] Navigateur : rapport HTML OWASP ZAP (`zap-report.html`).
- [ ] Navigateur : Prometheus `http://127.0.0.1:9090/targets` montrant `juice-shop-local` **`UP`**.
- [ ] Navigateur : Grafana `http://127.0.0.1:3001/d/dg82asynwq0aoe/juice-shop-local-podman-monitoring-devsecops-v2` (3 panels avec vraies données).
