# Scénario de démonstration (10 minutes) et commandes de démarrage

## 1. Commandes exactes pour démarrer / vérifier tous les services demain
> Aucun secret, token ou webhook Discord n'est écrit en clair ici. Tous les ports sont liés exclusivement à `127.0.0.1`.

```powershell
# 1. Vérifier Podman
podman machine list
# Si arrêtée : podman machine start

# 2. Démarrer les conteneurs existants si arrêtés (NE PAS démarrer upbeat_taussig !)
podman start jenkins juice-shop-local juice-shop-v2-test juice-shop-mon prometheus-local grafana-local

# 3. Vérifier les conteneurs et leurs ports (tous locaux 127.0.0.1)
podman ps --format "table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}"

# 4. Vérifier que l'agent Jenkins Windows est lancé
Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match "agent\.jar" } | Select-Object ProcessId, Name
# Si absent (remplacer <SECRET> par le secret affiché dans Jenkins > Nodes > windows-agent) :
# java -jar "C:\Users\MON PC\jenkins-agent\agent.jar" -url http://localhost:8080/ -secret <SECRET> -name windows-agent -webSocket -workDir "C:\Users\MON PC\jenkins-agent"

# 5. Vérifier les endpoints locaux
Invoke-WebRequest -Uri "http://localhost:8080/login" -UseBasicParsing | Select-Object StatusCode
Invoke-WebRequest -Uri "http://127.0.0.1:3000/api/Products" -UseBasicParsing | Select-Object StatusCode
Invoke-WebRequest -Uri "http://127.0.0.1:3201/api/Products" -UseBasicParsing | Select-Object StatusCode
Invoke-WebRequest -Uri "http://127.0.0.1:9090/-/ready" -UseBasicParsing | Select-Object StatusCode
Invoke-WebRequest -Uri "http://127.0.0.1:3001/api/health" -UseBasicParsing | Select-Object StatusCode

# 6. Générer un peu de trafic local sur juice-shop-mon pour animer le graphe HTTP Rate
podman run --rm --network monitoring-net --entrypoint /bin/sh docker.io/prom/prometheus:v3.2.1 -c "for i in 1 2 3 4 5; do wget -qO /dev/null http://juice-shop-mon:3000/api/Products ; done"

# 7. Lancer les 12 tests unitaires du Security Gate (hors ligne)
cd "C:\Users\MON PC\juice-shop-devops"
python -B security-gate-tests/test_security_gate.py

# 8. Tester en direct le script de couplage Jenkins -> Security Gate GHA (sur SHA 975883e02)
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "./scripts/check-gha-security-gate.ps1" -CommitSha "975883e02d024b36fd627d196f66e69f877dcfe8" -CheckName "Security Gate" -TimeoutSeconds 5 -PollIntervalSeconds 1
```

## 2. Scénario de démonstration complet (10 minutes)
| Temps | Étape | Support / URL | Message clé |
|---|---|---|---|
| **0:00 – 1:15** | Contexte & équipe | `01-synthese-et-equipe.md` | 5 étudiantes, périmètre définitif, vulnérabilités intentionnelles conservées |
| **1:15 – 2:30** | Architecture finale | `02-architecture-et-outils.md` (Mermaid) | Couplage réel GHA → Jenkins (même SHA), réseaux isolés, `127.0.0.1` |
| **2:30 – 4:15** | GitHub Actions & Security Gate | Workflow #17 (`8/8` SUCCESS, Gate `FAILURE` volontaire) + 12/12 tests unitaires | Nouvel avis High **`1253684`** (`GHSA-9239-v992-p74f`, `tar` `6.2.1` / `7.5.24`) détecté et bloqué |
| **4:15 – 5:30** | Image durcie `devsecops-v2` | `Dockerfile.devsecops` + `podman image inspect localhost/juice-shop:devsecops-v2` | Multi-stage distroless, `USER 65532`, Hadolint 1 vs 11, Trivy 42 (39 uniques) vs 61 |
| **5:30 – 7:15** | Pipeline Jenkins & Discord | `http://localhost:8080` → Build #25 `SUCCESS` + `check-gha-security-gate.ps1` | Trivy 42/39, Newman 32/32, ZAP 3 alertes, Nuclei 12 info, blocage promotion si Gate != `SUCCESS` |
| **7:15 – 8:45** | Monitoring Prometheus & Grafana | `http://127.0.0.1:9090/targets` + `http://127.0.0.1:3001/d/dg82asynwq0aoe/juice-shop-local-podman-monitoring-devsecops-v2` | Cible `UP`, RSS Memory réel, `http_requests_count` (corrigé depuis `http_requests_total`) |
| **8:45 – 9:30** | Kubernetes, Terraform & limites | `k8s/`, `terraform-kind/`, `scripts/deploy.ps1`, diagnostic cgroupfs | `kind v0.33.0` + `terraform v1.17.3` (`validate` OK) ; cause WSL2 rootless expliquée honnêtement |
| **9:30 – 10:00** | Synthèse & Q/R | `03-resultats-et-comparatifs.md` + `05-questions-reponses-jury.md` | Occurrences vs uniques, aucune fausse métrique |

## 3. Plan de secours détaillé
- **Si Internet est indisponible** :
  - Tout le socle local fonctionne hors ligne : Jenkins (`8080`), Juice Shop officiel (`3000`) et V2 (`3201`), Prometheus (`9090`), Grafana (`3001`), tests unitaires Security Gate (`12/12 OK`).
  - Rapports locaux dans `C:\Users\MON PC\devsecops-reports\` et artefacts Jenkins Build #25.
- **Si Jenkins échoue ou est lent** :
  - Ouvrir **Build #25 (`SUCCESS`)** et ses artefacts archivés (Trivy, Newman JUnit, ZAP HTML/JSON, Nuclei JSONL).
- **Si Kubernetes / Kind reste bloqué** :
  - Expliquer la cause technique précise vérifiée : la VM Podman WSL2 rootless a `cgroup_manager="cgroupfs"` et `Controllers=[]` sous `/non-systemd/...`.
  - Montrer `terraform validate` réussi sur `terraform-kind/`, `promtool check config` réussi sur `monitoring/prometheus-k8s.yml`, et le monitoring **live Prometheus + Grafana** sur `devsecops-v2`.

## 4. Checklist des captures d'écran à préparer
- [ ] GitHub : branches des 5 membres et historique sur `riham-security`.
- [ ] GitHub Actions : **Workflow #17** (`8/8` scanners verts + **Security Gate** rouge volontaire).
- [ ] Terminal : `python -B security-gate-tests/test_security_gate.py` (`Ran 12 tests ... OK`).
- [ ] Terminal : `check-gha-security-gate.ps1` sur SHA `975883e02` (`BLOCKED`, `Promotion: BLOQUEE`).
- [ ] Terminal : `podman image inspect localhost/juice-shop:devsecops-v2` (ID `02bc251a2c2d`, user `65532`).
- [ ] Jenkins : job `Juice-Shop-DevSecOps` + **Build #25 `SUCCESS`** + **Test Result** (32/32) + **Artifacts**.
- [ ] Discord : notifications `SUCCESS` et `FAILURE` (URL webhook masquée).
- [ ] Navigateur : rapport HTML OWASP ZAP (`zap-report.html`).
- [ ] Navigateur : Prometheus `http://127.0.0.1:9090/targets` montrant `juice-shop-local` **`UP`**.
- [ ] Navigateur : Grafana `http://127.0.0.1:3001/d/dg82asynwq0aoe/juice-shop-local-podman-monitoring-devsecops-v2` (3 panels avec vraies données).
- [ ] Terminal : `terraform validate` réussi dans `terraform-kind/` et `promtool check config` sur `monitoring/prometheus-k8s.yml`.
