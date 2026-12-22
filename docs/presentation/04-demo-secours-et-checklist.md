# Scénario de démonstration (10 minutes) et commandes de démarrage

## 1. Commandes exactes pour démarrer / vérifier tous les services demain
> Aucun secret, token ou webhook Discord n'est écrit en clair ici. Tous les ports sont liés exclusivement à `127.0.0.1`.

```powershell
# 1. Ajouter tools au PATH de la session si nécessaire
$env:Path = "$env:USERPROFILE\tools;$env:Path"

# 2. Vérifier les deux machines Podman (podman-machine-default reste Default=true)
podman machine list
# Si arrêtées : podman machine start podman-machine-default ; podman machine start podman-k8s

# 3. Démarrer les conteneurs existants sur podman-machine-default (NE PAS démarrer upbeat_taussig !)
podman --connection podman-machine-default start jenkins juice-shop-local juice-shop-v2-test juice-shop-mon prometheus-local grafana-local

# 4. Vérifier que l'agent Jenkins Windows est actif
Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match "agent\.jar" } | Select-Object ProcessId, Name

# 5. Vérifier le cluster Kind sur podman-k8s-root
podman --connection podman-k8s-root ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
kubectl --context kind-juice get nodes
kubectl --context kind-juice get pods,svc -n juice-shop
kubectl --context kind-juice get pods,svc -n monitoring

# 6. Ouvrir les 3 port-forwards Kubernetes dans des terminaux séparés (127.0.0.1 uniquement)
kubectl --context kind-juice port-forward --address 127.0.0.1 -n juice-shop svc/juice-shop 3202:80
kubectl --context kind-juice port-forward --address 127.0.0.1 -n monitoring svc/prometheus 9091:9090
kubectl --context kind-juice port-forward --address 127.0.0.1 -n monitoring svc/grafana 3003:3000

# 7. Vérifier tous les endpoints locaux
foreach ($u in @(
    "http://localhost:8080/login",
    "http://127.0.0.1:3000/api/Products",
    "http://127.0.0.1:3201/api/Products",
    "http://127.0.0.1:3202/api/Products",
    "http://127.0.0.1:9090/-/ready",
    "http://127.0.0.1:3001/api/health",
    "http://127.0.0.1:9091/-/ready",
    "http://127.0.0.1:3003/api/health"
)) {
    $c = (Invoke-WebRequest -Uri $u -UseBasicParsing -TimeoutSec 5).StatusCode
    Write-Host "$u -> HTTP $c"
}

# 8. Lancer les 12 tests unitaires du Security Gate (hors ligne)
cd "C:\Users\MON PC\juice-shop-devops"
python -B security-gate-tests/test_security_gate.py
```

## 2. Scénario de démonstration complet (10 minutes)
| Temps | Étape | Support / URL | Message clé |
|---|---|---|---|
| **0:00 – 1:00** | Contexte & équipe | `01-synthese-et-equipe.md` | 5 étudiantes, périmètre définitif, vulnérabilités intentionnelles conservées |
| **1:00 – 2:00** | Architecture finale | `02-architecture-et-outils.md` | Couplage GHA → Jenkins (même SHA), 2 VMs Podman isolées, `127.0.0.1` |
| **2:00 – 3:30** | GitHub Actions & Security Gate | Workflow #18 (`8/8` verts + Gate rouge volontaire) + `12/12` tests unitaires | Nouvel avis High **`1253684`** (`GHSA-9239-v992-p74f`, `tar`) détecté et bloqué |
| **3:30 – 4:30** | Image durcie `devsecops-v2` | `Dockerfile.devsecops` + `podman image inspect localhost/juice-shop:devsecops-v2` | Multi-stage distroless, `USER 65532`, Hadolint 1 vs 11, Trivy 42 (39 uniques) vs 61 |
| **4:30 – 6:15** | Pipeline Jenkins & Discord | `http://localhost:8080` → Build #25 `SUCCESS` & Build #26 (`Gate BLOCKED`, 4/4 scans, 9 artefacts, Discord) | Preuve réelle du blocage de promotion sur le même SHA + analyse locale préservée |
| **6:15 – 7:45** | Kubernetes & Terraform live | `kubectl get nodes,pods,svc -n juice-shop` + `http://127.0.0.1:3202` | `podman-k8s-root`, Kind `v1.37.0` Ready, Terraform `3 added, 0 changed, 0 destroyed`, probes OK |
| **7:45 – 9:15** | Monitoring K8s (Prometheus & Grafana) | `http://127.0.0.1:9091/targets` + `http://127.0.0.1:3003/d/eg82il8oycmpsd/juice-shop-kubernetes-monitoring` | Cible `juice-shop-k8s` **`UP`**, 3 panels réels (`up=1`, RSS, `http_requests_count`), correction BOM UTF-8 |
| **9:15 – 10:00** | Synthèse & Q/R | `03-resultats-et-comparatifs.md` + `05-questions-reponses-jury.md` | Occurrences vs uniques, secours local `9090`/`3001` intact |

## 3. Plan de secours détaillé
- **Si Internet est indisponible** : tout l'environnement local fonctionne hors ligne (Jenkins `8080`, Juice Shop `3000`/`3201`/`3202`, Prometheus `9090`/`9091`, Grafana `3001`/`3003`, tests Security Gate `12/12 OK`).
- **Si le cluster Kind (`podman-k8s`) ne répond plus** : basculer immédiatement sur la stack de secours **Podman locale** déjà prête : `http://127.0.0.1:3201`, Prometheus `http://127.0.0.1:9090/targets` (`UP`) et Grafana `http://127.0.0.1:3001/d/dg82asynwq0aoe/juice-shop-local-podman-monitoring-devsecops-v2`.
- **Si Jenkins est lent** : montrer les artefacts déjà archivés du **Build #25 (`SUCCESS`)** et du **Build #26 (`BLOCKED` par Gate GHA)**.

## 4. Checklist des captures d'écran à préparer
- [ ] GitHub : branches des 5 membres et commits progressifs `riham-security`.
- [ ] GitHub Actions : **Workflow #18** (`8/8` scanners verts + **Security Gate** rouge volontaire).
- [ ] Terminal : `python -B security-gate-tests/test_security_gate.py` (`Ran 12 tests ... OK`).
- [ ] Jenkins : **Build #25 `SUCCESS`** + **Build #26** (`BLOCKED`, 9/9 artefacts, `Decision de promotion`, Discord).
- [ ] Discord : notifications `SUCCESS` et `FAILURE` (URL webhook masquée).
- [ ] Terminal : `kubectl --context kind-juice get nodes` (`Ready`) et `get pods,svc -n juice-shop,monitoring`.
- [ ] Navigateur : Juice Shop dans Kubernetes (`http://127.0.0.1:3202`).
- [ ] Navigateur : Prometheus K8s `http://127.0.0.1:9091/targets` (`juice-shop-k8s` **`UP`**).
- [ ] Navigateur : Grafana K8s `http://127.0.0.1:3003/d/eg82il8oycmpsd/juice-shop-kubernetes-monitoring` (3 panels avec vraies données).
- [ ] Navigateur : rapport HTML OWASP ZAP (`zap-report.html`).
