# Scénario de démonstration (10 minutes) et commandes de démarrage

## 1. Commandes exactes pour démarrer / vérifier tous les services demain
> Aucun secret, token ou webhook Discord n'est écrit en clair ici. Tous les ports sont liés exclusivement à `127.0.0.1`.

```powershell
# 1. Vérifier que la machine Podman est démarrée
podman machine list
# Si arrêtée : podman machine start

# 2. Démarrer les conteneurs existants si arrêtés (NE PAS démarrer upbeat_taussig !)
podman start jenkins juice-shop-local juice-shop-v2-test juice-shop-mon prometheus-local grafana-local

# 3. Vérifier l'état des conteneurs et des ports (tous sur 127.0.0.1)
podman ps --format "table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}"

# 4. Vérifier que l'agent Jenkins Windows est actif (si absent, relancer avec le secret depuis l'UI Jenkins)
Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match "agent\.jar" } | Select-Object ProcessId, Name
# Relance si nécessaire (remplacer <SECRET> par le secret affiché dans Jenkins > Nodes > windows-agent) :
# java -jar "C:\Users\MON PC\jenkins-agent\agent.jar" -url http://localhost:8080/ -secret <SECRET> -name windows-agent -webSocket -workDir "C:\Users\MON PC\jenkins-agent"

# 5. Vérifier tous les endpoints locaux
Invoke-WebRequest -Uri "http://localhost:8080/login" -UseBasicParsing | Select-Object StatusCode
Invoke-WebRequest -Uri "http://127.0.0.1:3000/api/Products" -UseBasicParsing | Select-Object StatusCode
Invoke-WebRequest -Uri "http://127.0.0.1:3201/api/Products" -UseBasicParsing | Select-Object StatusCode
Invoke-WebRequest -Uri "http://127.0.0.1:3201/metrics" -UseBasicParsing | Select-Object StatusCode
Invoke-WebRequest -Uri "http://127.0.0.1:9090/-/ready" -UseBasicParsing | Select-Object StatusCode
Invoke-WebRequest -Uri "http://127.0.0.1:3001/api/health" -UseBasicParsing | Select-Object StatusCode

# 6. Générer un peu de trafic local pour animer le graphe HTTP Requests Rate dans Grafana
podman run --rm --network monitoring-net --entrypoint /bin/sh docker.io/prom/prometheus:v3.2.1 -c "for i in 1 2 3 4 5; do wget -qO /dev/null http://juice-shop-mon:3000/api/Products ; done"

# 7. Lancer les 11 tests unitaires du Security Gate (hors ligne)
cd "C:\Users\MON PC\juice-shop-devops"
python -B security-gate-tests/test_security_gate.py
```

## 2. Scénario de démonstration complet (10 minutes)
| Temps | Étape | Support / URL | Message clé |
|---|---|---|---|
| **0:00 – 1:15** | Contexte & équipe | `01-synthese-et-equipe.md` | 5 étudiantes, périmètre définitif, vulnérabilités intentionnelles conservées |
| **1:15 – 2:30** | Architecture globale | `02-architecture-et-outils.md` (Mermaid) | Parallélisme GHA / Jenkins, réseaux isolés, exposition locale `127.0.0.1` |
| **2:30 – 4:15** | GitHub Actions & Security Gate | Onglet Actions GitHub + `python -B security-gate-tests/test_security_gate.py` | 9 jobs automatisés, baseline `INITIAL_UNREVIEWED`, blocage des régressions (11/11 OK) |
| **4:15 – 5:30** | Image durcie `devsecops-v2` | `Dockerfile.devsecops` + `podman image inspect localhost/juice-shop:devsecops-v2` | Multi-stage distroless, `USER 65532`, Hadolint 1 warning vs 11, Trivy 42 (39 uniques) vs 61 |
| **5:30 – 7:15** | Pipeline Jenkins & Discord | `http://localhost:8080` → **Build #25 `SUCCESS`** + Discord | Image dédiée au commit, Trivy 42/39, Newman 32/32, ZAP 3 alertes, Nuclei 12 info, retry `npm ci` efficace |
| **7:15 – 8:45** | Monitoring Prometheus & Grafana | `http://127.0.0.1:9090/targets` + `http://127.0.0.1:3001/d/dg82asynwq0aoe/juice-shop-local-podman-monitoring-devsecops-v2` | Cible `UP`, RSS Memory réel, `http_requests_count` (corrigé depuis `http_requests_total`) |
| **8:45 – 9:30** | Kubernetes, Terraform & limites | `k8s/`, `terraform-kind/`, `scripts/deploy.ps1`, `06-integration-gha-jenkins.md` | `kind v0.33.0` + `terraform v1.17.3` (`validate` OK) ; limite WSL2 rootless `cgroupfs` expliquée honnêtement |
| **9:30 – 10:00** | Synthèse & Q/R | `03-resultats-et-comparatifs.md` + `05-questions-reponses-jury.md` | Occurrences vs uniques, aucune fausse métrique, pistes d'évolution maîtrisées |

## 3. Plan de secours détaillé
- **Si Internet est indisponible** :
  - Tout le socle local fonctionne hors ligne : Jenkins (`8080`), Juice Shop officiel (`3000`), Juice Shop V2 (`3201`), Prometheus (`9090`), Grafana (`3001`), tests unitaires Security Gate (`11/11 OK`).
  - Les rapports sauvegardés sont dans `C:\Users\MON PC\devsecops-reports\` et dans les artefacts Jenkins du **Build #25**.
- **Si Jenkins échoue ou est lent** :
  - Ouvrir directement **Build #25 (`SUCCESS`)** et ses artefacts archivés (Trivy, Newman JUnit, ZAP HTML/JSON, Nuclei JSONL). **Build #21 (`SUCCESS`)** reste aussi archivé.
- **Si Kubernetes / Kind reste bloqué** :
  - Expliquer la cause technique précise vérifiée : la VM Podman WSL2 rootless a `cgroup_manager="cgroupfs"` et **zéro contrôleur cgroup délégué (`Controllers=[]`)** sous `/non-systemd/...`.
  - Montrer `terraform validate` réussi sur `terraform-kind/`, `promtool check config` réussi sur `monitoring/prometheus-k8s.yml`, et la pile **équivalente live Prometheus + Grafana** sur `devsecops-v2` (`127.0.0.1:9090` / `127.0.0.1:3001`).

## 4. Checklist des captures d'écran à préparer
- [ ] GitHub : branches des 5 membres et historique progressif sur `riham-security`.
- [ ] GitHub Actions : vue des 9 jobs + `GITHUB_STEP_SUMMARY` + artefacts.
- [ ] Terminal : `python -B security-gate-tests/test_security_gate.py` (`Ran 11 tests ... OK`).
- [ ] Terminal : `podman image inspect localhost/juice-shop:devsecops-v2` (ID `02bc251a2c2d`, user `65532`).
- [ ] Jenkins : job `Juice-Shop-DevSecOps` + **Build #25 `SUCCESS`**.
- [ ] Jenkins : onglet **Test Result** (Newman 32/32) et **Artifacts** (Trivy, ZAP, Nuclei).
- [ ] Discord : notifications `SUCCESS` et `FAILURE` (URL webhook masquée).
- [ ] Navigateur : rapport HTML OWASP ZAP (`zap-report.html`).
- [ ] Navigateur : Prometheus `http://127.0.0.1:9090/targets` montrant `juice-shop-local` **`UP`**.
- [ ] Navigateur : Grafana `http://127.0.0.1:3001/d/dg82asynwq0aoe/juice-shop-local-podman-monitoring-devsecops-v2` (3 panels avec vraies données).
- [ ] Terminal : `terraform validate` réussi dans `terraform-kind/` et `promtool check config` sur `monitoring/prometheus-k8s.yml`.
