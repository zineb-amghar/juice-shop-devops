# Statut de finalisation DevSecOps — OWASP Juice Shop

*Dernière mise à jour : 2026-12-22*
*Branche de travail : `riham-security` (aucune modification sur `master` ni sur les branches des autres membres)*

## Périmètre définitif retenu
Git, GitHub, GitHub Actions, Jenkins, Gitleaks, Semgrep, Njsscan, Hadolint, npm audit, Trivy (Filesystem, Config, Image), Postman, Newman, OWASP ZAP, Nuclei, Podman, Kubernetes, Kind, Terraform, Prometheus, Grafana, Discord et le Security Gate Python.

**Exclus définitivement** : Grype, Dockle, DefectDojo, SonarQube (remplacé par Semgrep), MScanner.

---

## 1. Tâches terminées
- **Diagnostic initial** : Git, branches distantes (`git fetch origin`), espace disque (`16.24 Go` libres sur `C:`), Podman (conteneurs, images, volumes `jenkins_home`, `trivy-cache`, `nuclei-templates`), outils locaux (`python 3.13.17`, `node v24.22.3`, `newman`, `java 21`, `kubectl v1.36.1`, `podman 6.1.4`).
- **Archive validée** : `C:\Users\MON PC\devsecops-reports\trivy\juice-shop-v2.tar` (345.65 Mo) vérifiée via SHA-256 (`495CFB427A8987CED54EAB3D8F7A5A05FCFFF95A42FE629765E2672C9AA058B9`, match confirmé).
- **Image personnalisée** : `localhost/juice-shop:devsecops-v2` (`02bc251a2c2d`, non-root `User=65532`, distroless) active sur `127.0.0.1:3201` (HTTP 200 sur `/api/Products` et `/metrics`).
- **Récupération des contributions** (sans écraser `README.md` ni `.gitignore`) :
  - Loubna (`999b2717c`) : `README-monitoring-scanners.md`, `monitoring/prometheus-k8s.yml`, `monitoring/grafana-dashboard-k8s.json` (`scripts/run-grype.ps1` et `scripts/run-dockle.ps1` retirés de `riham-security` suite à la modification du périmètre).
  - Zineb (`6d6785324`) : `scripts/deploy.ps1`, `scripts/cleanup.ps1` (adaptés pour `devsecops-v2`, réutilisation du TAR vérifié, `kube_context`, port local `3202:80`).
  - Fatima (`4663e6fe8`, `cff74ebb0`, `origin/fatimaEzahra`) : `tests-appsec/reports/nuclei/2026-12-22-Nuclei-Report.md`, `tests-appsec/reports/zap/2026-12-22-ZAP-Report-localhost.xml`, `tests-appsec/reports/newman/newman-report-safe.xml`.
- **Nettoyage et vérifications sécurité des rapports importés** :
  - `tests-appsec/reports/zap/2026-12-22-ZAP-Report-localhost.xml` : 146 fins de ligne nettoyées (espaces inutiles uniquement), XML valide, 8 alertes conservées à l'identique (`git diff --check` = 0).
  - `README-monitoring-scanners.md` : UTF-8 sans BOM validé.
  - Contrôle de secrets/tokens sur les 3 rapports importés : **0 détection**.
- **Security Gate** : 11/11 tests unitaires réussis (`0.090s`) ; fixtures `gitleaks-failure.json` et `test_security_gate.py` vérifiées (chaînes synthétiques uniquement). Baseline conservée en `INITIAL_UNREVIEWED`.
- **GitHub Actions (`.github/workflows/devsecops-ci.yml`)** : ajout de `Dockerfile.devsecops` dans `source-verification`, `hadolint-scan` et `trivy-config-scan` (non modifié depuis la demande de gel).
  - Hadolint local sur `Dockerfile.devsecops` : 1 warning (`DL3007`, tag `:latest`), 0 erreur (vs 11 alertes sur `Dockerfile` officiel).
  - Trivy Config local sur `Dockerfile.devsecops` : 25 contrôles réussis, 2 échecs (`DS-0001` MEDIUM, `DS-0026` LOW).
- **Jenkinsfile & Dockerfile.devsecops** :
  - Diagnostic réseau confirmé (Windows, Podman machine et conteneur Jenkins joignent GitHub port 443).
  - Build 22 : échec transitoire GitHub 443 + `MissingContextVariableException: hudson.FilePath` dans `post { always }`.
  - Build 23 : `ECONNRESET` dans `npm ci --include=dev`.
  - Build 24 : `esbuild ETXTBSY` dans `npm ci --include=dev`.
  - Correctifs appliqués : `skipDefaultCheckout(true)`, `timeout(90 min)`, `retry(3)` sur `checkout scm`, fallback `node('built-in')` pour la notification Discord, suppression de `discord-payload.json`, `npm_config_fetch_retries=5` + `--foreground-scripts` + retry dans `Dockerfile.devsecops`.
- **Prometheus & Grafana** :
  - Cible Prometheus corrigée vers `juice-shop.juice-shop.svc.cluster.local:80`.
  - Requête Grafana corrigée vers `http_requests_count` (vérifiée sur `http://127.0.0.1:3201/metrics`).
- **Kubernetes & Terraform** :
  - `k8s/10-deployment.yaml` et `terraform-kind/variables.tf` passés à `localhost/juice-shop:devsecops-v2`.
  - `scripts/deploy.ps1` et `scripts/cleanup.ps1` validés syntaxiquement (PowerShell Parser OK).
  - Port `3202` vérifié libre ; port `3100` (Newman CI) vérifié libre.
- **Documentation de présentation** : créée dans `docs/presentation/` (`01` à `05`).

## 2. Tâches en cours
- **Jenkins Build #25** (auto-déclenché par Poll SCM suite au push `f338488bd..975883e02` sur `riham-security`) : a passé `checkout scm` et `Verification du code source`, et exécute `podman build` (a déclenché le retry après un `ECONNRESET` dans `npm ci`).
- **GitHub Actions** : correction personnelle de Semgrep prévue par l'utilisatrice (`.github/workflows/devsecops-ci.yml` et fichiers Security Gate gelés).

## 3. Tâches bloquées / reportées
- **Déploiement Kubernetes live (Kind + Terraform)** : `kind` et `terraform` ne sont **pas installés** sur ce poste Windows (aucun `~/.kube/config`). Non installés sans autorisation pour préserver l'espace disque (`16.24 Go` libres) et les contraintes.
- **Déploiement live Prometheus / Grafana** : aucune image Prometheus/Grafana présente localement dans Podman ; déploiement live non exécuté sans téléchargement préalable / cluster Kind.
- **Push supplémentaire** : en attente de l'autorisation explicite de l'utilisatrice (les commits locaux de nettoyage XML et de documentation ne seront pas poussés avant accord).

## 4. Commits réalisés sur `riham-security`
| Commit | Statut push | Message |
|---|---|---|
| `0259b5b1a` | Poussé | `chore(integration): recover approved team files from Loubna, Zineb and Fatima` |
| `744fffc99` | Poussé | `chore(monitoring): align scope and adapt Prometheus/Grafana to K8s service and real metrics` |
| `67c318fc9` | Poussé | `feat(ci): include Dockerfile.devsecops in Hadolint and Trivy Config jobs` |
| `426881800` | Poussé | `fix(ci): harden Jenkins checkout, Discord post fallback, and npm ci retries` |
| `975883e02` | Poussé | `fix(k8s): target devsecops-v2 image, reuse verified TAR archive, use port 3202` |
| *(à suivre)* | **Local uniquement** | Nettoyage espaces fin de ligne ZAP XML + documentation `docs/` |

> **Note de transparence** : Le push fast-forward `f338488bd..975883e02` sur `origin/riham-security` a été effectué avant la réception de l'instruction de demande d'autorisation préalable. Aucun push supplémentaire ne sera exécuté sans accord explicite.

## 5. Limitations et prochaines actions
1. Surveiller le résultat final de **Jenkins Build #25** (en cas d'instabilité réseau persistante sur `npm ci`, s'appuyer sur Build #21 `SUCCESS` et les rapports locaux vérifiés pour la démo de demain).
2. Corriger **Semgrep** dans GitHub Actions (action personnelle de l'utilisatrice).
3. Mettre à jour `GithubProjectProperty` dans la configuration UI Jenkins (`config.xml`), qui pointe encore vers l'ancienne URL `https://github.com/amgharz270-creator/juice-shop-devops/` alors que `GitSCM` pointe bien vers `https://github.com/zineb-amghar/juice-shop-devops.git`.
4. Prendre les captures d'écran listées dans `docs/presentation/04-demo-secours-et-checklist.md`.
5. Autoriser (ou non) le push final des derniers commits locaux (`tests-appsec/reports/zap/2026-12-22-ZAP-Report-localhost.xml` + `docs/`).
6. Ne pas redémarrer le conteneur arrêté `upbeat_taussig` (exposé sur `0.0.0.0:3000`).
7. Envisager ultérieurement (hors démo demain) l'installation de `kind`/`terraform` pour tester `scripts/deploy.ps1` et la validation réelle du dashboard Prometheus/Grafana, ainsi que le couplage API entre GitHub Actions Security Gate et Jenkins.
