# Scénario de démonstration (5 à 10 minutes) et commandes

## 1. Commandes de démarrage rapide (avant de passer devant le professeur)
```powershell
# Vérifier Podman et les conteneurs actifs
podman ps --format "table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}"

# Vérifier les endpoints locaux (AUCUNE exposition publique)
Invoke-WebRequest -Uri "http://localhost:8080/login" -UseBasicParsing | Select-Object StatusCode
Invoke-WebRequest -Uri "http://127.0.0.1:3201/api/Products" -UseBasicParsing | Select-Object StatusCode
Invoke-WebRequest -Uri "http://127.0.0.1:3201/metrics" -UseBasicParsing | Select-Object StatusCode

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
| **4:00 – 6:00** | Jenkins & Discord | `http://localhost:8080` → Job `Juice-Shop-DevSecOps` (Build 21 SUCCESS, artefacts Trivy/Newman/ZAP/Nuclei, notification Discord) | Tout s'exécute sur l'image construite pour le commit, réseaux isolés `--internal` |
| **6:00 – 7:00** | Kubernetes, Terraform & Monitoring | `scripts/deploy.ps1`, `monitoring/prometheus-k8s.yml`, `monitoring/grafana-dashboard-k8s.json`, curl `/metrics` | Adaptation au service réel `juice-shop.juice-shop.svc.cluster.local:80` et à `http_requests_count` |
| **7:00 – 8:00** | Bilan & limites honnêtes | `03-resultats-et-comparatifs.md` | Occurrences vs uniques, Kind/Terraform non installés sur ce poste, découplage GHA/Jenkins |

## 3. Plan de secours (si Internet, Jenkins ou Kubernetes échoue)
- **Si Internet tombe** :
  - S'appuyer sur les conteneurs locaux déjà démarrés (`localhost:8080`, `127.0.0.1:3201`).
  - Montrer les rapports locaux déjà générés dans `C:\Users\MON PC\devsecops-reports\` et les tests unitaires hors ligne du Security Gate.
- **Si Jenkins est lent ou en échec** :
  - Ouvrir directement **Build #21 (SUCCESS)** et ses artefacts archivés (Trivy, Newman JUnit, ZAP HTML/JSON, Nuclei JSONL).
  - Montrer les rapports locaux `trivy-v2-image.json`, `zap-report.html`, `nuclei-report.jsonl`.
- **Si Kubernetes / Kind n'est pas installé** :
  - Expliquer honnêtement que `kind` et `terraform` ne sont pas installés sur ce poste Windows (`16.24 Go` libres).
  - Présenter `k8s/`, `terraform-kind/`, `scripts/deploy.ps1` (réutilisation de `juice-shop-v2.tar` vérifié par SHA-256) et `monitoring/prometheus-k8s.yml` + `monitoring/grafana-dashboard-k8s.json`.
  - Démontrer `/metrics` en direct sur `http://127.0.0.1:3201/metrics`.

## 4. Checklist des captures d'écran à préparer
- [ ] GitHub : graphe des branches des 5 membres et derniers commits `riham-security`.
- [ ] GitHub Actions : exécution des 9 jobs + résumé `GITHUB_STEP_SUMMARY` + artefacts.
- [ ] Terminal : sortie `python -B security-gate-tests/test_security_gate.py` (`Ran 11 tests ... OK`).
- [ ] Jenkins : vue d'ensemble du job `Juice-Shop-DevSecOps` + Build #21 `SUCCESS`.
- [ ] Jenkins : onglet **Test Result** (Newman 32/32) et **Artifacts** (Trivy, ZAP, Nuclei).
- [ ] Discord : notifications `SUCCESS` et `FAILURE` (avec URL webhook masquée).
- [ ] Podman Desktop : conteneurs locaux (`127.0.0.1`), image `localhost/juice-shop:devsecops-v2` (`02bc251a2c2d`, user `65532`).
- [ ] Navigateur : rapport HTML OWASP ZAP (`zap-report.html`).
- [ ] Navigateur : `http://127.0.0.1:3201/metrics` montrant `http_requests_count` et `process_resident_memory_bytes`.
- [ ] (Si installé ultérieurement) `kubectl get pods,svc -n juice-shop`, cible Prometheus `UP` et dashboard Grafana.
