# Statut de finalisation DevSecOps — OWASP Juice Shop

*Dernière mise à jour : 2026-12-22*
*Branche de travail : `riham-security` (aucun merge vers `master`, aucun outil hors périmètre)*

## Périmètre définitif retenu
Git, GitHub, GitHub Actions, Jenkins, Gitleaks, Semgrep, Njsscan, Hadolint, npm audit, Trivy (Filesystem, Config, Image), Postman, Newman, OWASP ZAP, Nuclei, Podman, Kubernetes, Kind, Terraform, Prometheus, Grafana, Discord et le Security Gate Python.

**Exclus définitivement** : Grype, Dockle, DefectDojo, SonarQube (remplacé par Semgrep), MScanner.

---

## 1. Toutes les fonctionnalités validées en direct
- **Nettoyage ciblé non destructif** :
  - `npm.cmd cache clean --force`, `python -m pip cache purge` (`955,4 Mo`), fichiers temporaires `>24h` non verrouillés (`823,78 Mo`). Aucun fichier personnel (`Downloads`, `Documents`, `Desktop`) ni archive V1/V2 ni rapport touchés.
  - `podman --connection podman-machine-default image prune -f` (sans `-a`, sans `system prune`, aucun volume/conteneur/image taguée supprimé) : stockage images ramené de `14,43 Go` (82 images) à `8,15 Go` (34 images).
- **GitHub Actions Workflow #18 (`97f29f449`)** : **8/8 scanners `success`** (dont **Semgrep**), **`Security Gate` `failure` volontaire** (`security-gate-result` `356B`). Avis bloquant confirmé localement : **`1253684`** (`GHSA-9239-v992-p74f`, `tar 6.2.1` / `7.5.24`). Baseline `INITIAL_UNREVIEWED` intacte.
- **Security Gate Python** : **12/12 tests unitaires OK** (`0.118s`), affichage trié des `Advisory ID`.
- **Jenkins (sur `podman-machine-default`, `Default=true`, `http://localhost:8080`)** :
  - **Build #25 (`SUCCESS`)** : référence verte complète (`lastStableBuild = 25`).
  - **Build #26 (`97f29f449`)** : validation complète du couplage Gate GHA (`BLOCKED`, `promotionAllowed=false`), image `ci-26-97f29f449eeb` (`USER 65532`), Trivy **42 (35/7)**, Newman **32/32**, ZAP **3**, Nuclei **12 `info`**, **9/9 artefacts archivés**, **`Decision de promotion` : `FAILURE` volontaire**, **`Notification Discord envoyee`**.
  - **Build #27 (`70851972b`)** : déclenché malgré `PathRestriction` (avertissement Jenkins `DEPRECATED` avec `<lightweight>true</lightweight>`) — mêmes résultats propres (`BLOCKED`, Trivy 42, Newman 32/32, ZAP 3, Nuclei 12, Discord envoyé).
- **Seconde machine Podman rootful isolée `podman-k8s`** :
  - 2 vCPU, 3 GiB RAM, 20 Go sparse disk ; `podman-machine-default` reste **`Default=true`**.
  - Cluster **Kind `juice`** (`juice-control-plane`, Kubernetes **`v1.37.0`**) : **`Ready`**, tous les pods système `1/1 Running`.
  - `kubectl.exe v1.36.1` restauré dans `C:\Users\MON PC\tools\` (SHA-256 `538F4229...13900` vérifié).
  - 3 images chargées dans Kind **sans retéléchargement Internet** : `localhost/juice-shop:devsecops-v2` (depuis `juice-shop-v2.tar` vérifié SHA-256), `docker.io/prom/prometheus:v3.2.1`, `docker.io/grafana/grafana-oss:11.5.2`.
- **Terraform + Kubernetes (`juice-shop`)** :
  - `terraform init`, `terraform validate`, `terraform plan` (**`3 to add, 0 to change, 0 destroyed`**), **`terraform apply`** réussi (`Apply complete!`).
  - `deployment.apps/juice-shop` : **`1/1 Running`**, image `localhost/juice-shop:devsecops-v2`, non-root `65532`, readiness/liveness probes actives sur `/`.
  - Accessible localement : **`http://127.0.0.1:3202/`**, `/api/Products` et `/metrics` → **HTTP 200**.
- **Monitoring Kubernetes (`monitoring`)** :
  - **Prometheus K8s (`http://127.0.0.1:9091`)** : `1/1 Running`, cible **`juice-shop-k8s`** (`http://juice-shop.juice-shop.svc.cluster.local:80/metrics`) → **`health=up`**, `lastError=''`.
  - **Grafana K8s (`http://127.0.0.1:3003/d/eg82il8oycmpsd/juice-shop-kubernetes-monitoring`)** : `1/1 Running`, **0 erreur de provisioning** après suppression du **BOM UTF-8** hérité de Windows dans `monitoring/grafana-dashboard-k8s.json` et `monitoring/prometheus-k8s.yml`.
  - **3/3 panels vérifiés avec métriques réelles** :
    - Panel 1 (`up{job="juice-shop-k8s"}`) = **`1`**
    - Panel 2 (`process_resident_memory_bytes{job="juice-shop-k8s"}`) = **`157 683 712`** octets (~150,4 MiB)
    - Panel 3 (`sum by (status_code) (rate(http_requests_count{job="juice-shop-k8s"}[5m]))`) = **`0.1754` req/s** (`2XX`)
- **Monitoring Podman local de secours intact** : `jenkins` (`8080`), `juice-shop-local` (`3000`), `juice-shop-custom-test` (`3200`), `juice-shop-v2-test` (`3201`), `prometheus-local` (`9090`, target **`up`**), `grafana-local` (`3001`) → tous **HTTP 200**. `upbeat_taussig` reste arrêté.
- **Ressources finales** : **`C:` `13,56 Go` libres** (bien au-dessus de `6 Go`) | **`RAM` `2,01 Go` libres** (les 2 VMs Podman + Chrome + VS Code tournent simultanément ; fermer Chrome/VS Code inutilisés libérera encore ~3–4 Go pour demain).

## 2. Limitations mineures documentées
- **`PathRestriction` Jenkins** : l'option `Excluded Regions: docs/.*` configurée dans `config.xml` affiche un avertissement `DEPRECATED` sur un job Pipeline (`<lightweight>true</lightweight>`) et n'a pas empêché **Build #27** sur `70851972b`. Solution future : migrer vers le *Pipeline-native SCM polling* ou désactiver temporairement Poll SCM avant les commits purement documentaires.
- **Port-forwards Kubernetes** (`3202`, `9091`, `3003`) : liés à `127.0.0.1` tant que les processus `kubectl port-forward` sont actifs (commandes exactes de relance dans `docs/presentation/04-demo-secours-et-checklist.md`).
- **Artifacts GitHub Actions (`zip`)** : HTTP `401` sans token d'authentification ; le mécanisme Jenkins utilise l'API publique `check-runs` sans token requis.
- **Sécurité intentionnelle** : l'avis npm `1253684` (`tar`) n'a pas été corrigé et la baseline reste `INITIAL_UNREVIEWED`.

## 3. Commits locaux en attente d'autorisation de push
*(Voir le bilan final — aucun push effectué après `70851972b`.)*
