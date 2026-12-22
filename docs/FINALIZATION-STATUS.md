# Statut de finalisation DevSecOps — OWASP Juice Shop

*Dernière mise à jour : 2026-12-22*
*Branche de travail : `riham-security` (aucun `git push` effectué depuis le dernier accord ; `.github/workflows/devsecops-ci.yml` et les fichiers Security Gate sont gelés)*

## Périmètre définitif retenu
Git, GitHub, GitHub Actions, Jenkins, Gitleaks, Semgrep, Njsscan, Hadolint, npm audit, Trivy (Filesystem, Config, Image), Postman, Newman, OWASP ZAP, Nuclei, Podman, Kubernetes, Kind, Terraform, Prometheus, Grafana, Discord et le Security Gate Python.

**Exclus définitivement** : Grype, Dockle, DefectDojo, SonarQube (remplacé par Semgrep), MScanner.

---

## 1. Tâches terminées
- **Diagnostic initial** : Git, branches distantes, espace disque (**13.77 Go libres** sur `C:` après installation de Kind, Terraform et pull des images Prometheus/Grafana), Podman (conteneurs, images, volumes `jenkins_home`, `trivy-cache`, `nuclei-templates`).
- **Outils officiels installés et vérifiés (SHA-256)** :
  - `kind v0.33.0` (`C:\Users\MON PC\tools\kind.exe`, SHA-256 `4B22ADAA...C9FC` vérifié).
  - `Terraform v1.17.3` (`C:\Users\MON PC\tools\terraform.exe`, SHA-256 `21755094...1B9` vérifié).
  - `kubectl v1.36.1` déjà présent et opérationnel.
  - `C:\Users\MON PC\tools` ajouté au `PATH` utilisateur persistant.
- **Jenkins Build #25 — `SUCCESS` complet** (auto-déclenché par Poll SCM sur `975883e02d024b36fd627d196f66e69f877dcfe8`) :
  - Le retry ajouté dans `Dockerfile.devsecops` a **sauvé le build** après un `ECONNRESET` transitoire dans `npm ci --include=dev`.
  - Image construite : `localhost/juice-shop:ci-25-975883e02d02` (`1bcb8a5124d3`, non-root `USER 65532`).
  - Trivy Image : **42 occurrences (35 HIGH, 7 CRITICAL), 39 CVE uniques** (contre 61/51/10 sur Build #21).
  - Newman API Tests : **32 assertions, 0 échec**.
  - OWASP ZAP Baseline : **3 alertes** (CSP Not Set `Medium`, Cross-Domain Misconfiguration `Medium`, Modern Web Application `Informational`, 5 occurrences chacune).
  - Nuclei DAST (`tech,headers`) : **12 détections `info`**.
  - Artefacts archivés dans Jenkins (`image-metadata.json`, `trivy-report.json`, `newman-report.xml`, `zap-report.html/json`, `nuclei-report.jsonl/scan.log/summary.json`).
  - **Notification Discord envoyée**.
  - Permalinks Jenkins confirmés : `lastStableBuild = 25`, `lastSuccessfulBuild = 25`.
- **Archive & image personnalisée V2** : `localhost/juice-shop:devsecops-v2` (`02bc251a2c2d`, user `65532`) opérationnelle sur `127.0.0.1:3201` ; `C:\Users\MON PC\devsecops-reports\trivy\juice-shop-v2.tar` (`345.65 Mo`) vérifié par SHA-256.
- **Validation Terraform** : `terraform init -backend=false` et `terraform validate` dans `terraform-kind/` : **Success! The configuration is valid.** (provider `hashicorp/kubernetes v2.38.0`).
- **Validation Prometheus (config K8s + locale)** :
  - `promtool check config monitoring/prometheus-k8s.yml` : **SUCCESS**.
  - `promtool check config monitoring/prometheus-local.yml` : **SUCCESS**.
- **Déploiement live Prometheus & Grafana (Podman local, réseau isolé `monitoring-net`)** :
  - Images officielles récupérées : `docker.io/prom/prometheus:v3.2.1` (296 MB), `docker.io/grafana/grafana-oss:11.5.2` (572 MB).
  - Conteneurs actifs :
    - `juice-shop-mon` (`localhost/juice-shop:devsecops-v2`, interne uniquement, **aucun port hôte exposé**).
    - `prometheus-local` (`127.0.0.1:9090`, rétention `2h`).
    - `grafana-local` (`127.0.0.1:3001`, Viewer anonyme local pour démonstration).
  - **Cible Prometheus vérifiée** : `http://juice-shop-mon:3000/metrics` → **`health=up`**, `lastError=''`.
  - **Dashboard Grafana vérifié de bout en bout** (`http://127.0.0.1:3001/d/dg82asynwq0aoe/juice-shop-local-podman-monitoring-devsecops-v2`) :
    - Datasource `Prometheus` (`uid=prometheus`, `url=http://prometheus-local:9090`).
    - Panel 1 — `up{job="juice-shop-local"}` = **`1`** (`UP`).
    - Panel 2 — `process_resident_memory_bytes{job="juice-shop-local"}` = **`170 545 152`** octets (~162.6 MiB).
    - Panel 3 — `sum by (status_code) (rate(http_requests_count{job="juice-shop-local"}[5m]))` = **`0.021` req/s** (`status_code="2XX"` après trafic de test local).
- **Récupération et nettoyage des contributions** :
  - Loubna (`999b2717c`) : `README-monitoring-scanners.md` (UTF-8 sans BOM), `monitoring/prometheus-k8s.yml`, `monitoring/grafana-dashboard-k8s.json` (Grype/Dockle retirés de `riham-security`).
  - Zineb (`6d6785324`) : `scripts/deploy.ps1`, `scripts/cleanup.ps1` (adaptés pour `devsecops-v2`, archive TAR vérifiée SHA-256, port `3202:80`).
  - Fatima (`4663e6fe8`, `cff74ebb0`, `origin/fatimaEzahra`) : `2026-12-22-Nuclei-Report.md`, `2026-12-22-ZAP-Report-localhost.xml` (146 espaces fin de ligne nettoyés, XML valide, `git diff --check` = 0), `newman-report-safe.xml`.
  - Contrôle de secrets sur les 3 rapports importés : **0 détection**.
- **Security Gate** : 11/11 tests unitaires OK (`0.090s`), baseline `INITIAL_UNREVIEWED` non modifiée.
- **Documentation de présentation** : `docs/presentation/01` à `05` actualisés avec les résultats réels du Build #25 et du monitoring live.

## 2. Tâches en attente / coordonnées
- **Correction Semgrep dans GitHub Actions** : en cours personnellement par l'utilisatrice (`.github/workflows/devsecops-ci.yml` et fichiers Security Gate **non modifiés**).
- **Push Git coordonné** : **aucun push exécuté** sur les derniers commits locaux ; en attente du signal de l'utilisatrice.

## 3. Tâche bloquée (limitation environnement)
- **Création du cluster Kind (`kind create cluster --name juice`)** :
  - Erreur exacte : `ERROR: failed to create cluster: running kind with rootless provider requires setting systemd property "Delegate=yes"`.
  - Cause vérifiée dans la VM WSL2 `podman-machine-default` : la machine tourne en mode **rootless** (`Rootful=false`) et `/usr/share/containers/containers.conf.d/999-podman-machine-wsl-cgroupfs.conf` impose `cgroup_manager="cgroupfs"` (au lieu de `systemd`, bien que `delegate.conf` existe sous `/etc/systemd/system/user@.service.d/`).
  - Décision conservatrice : **ne pas basculer la machine Podman en rootful ni réinitialiser WSL2**, afin de ne pas risquer de perturber Jenkins (`jenkins_home`), les volumes `trivy-cache`/`nuclei-templates` ou les conteneurs en cours la veille de la soutenance.
  - En conséquence, **le déploiement `terraform apply` et le `port-forward 127.0.0.1:3202:80` n'ont pas pu être exécutés** (port `3202` toujours libre). En revanche, `terraform validate`, `promtool check config` (K8s), `monitoring/k8s-monitoring.yaml` et le déploiement Podman équivalent de Prometheus/Grafana sur `devsecops-v2` sont **validés et actifs**.

## 4. Commits sur `riham-security`
| Commit | Statut push | Message |
|---|---|---|
| `0259b5b1a` | Poussé | `chore(integration): recover approved team files from Loubna, Zineb and Fatima` |
| `744fffc99` | Poussé | `chore(monitoring): align scope and adapt Prometheus/Grafana to K8s service and real metrics` |
| `67c318fc9` | Poussé | `feat(ci): include Dockerfile.devsecops in Hadolint and Trivy Config jobs` |
| `426881800` | Poussé | `fix(ci): harden Jenkins checkout, Discord post fallback, and npm ci retries` |
| `975883e02` | Poussé | `fix(k8s): target devsecops-v2 image, reuse verified TAR archive, use port 3202` |
| `e386b09d4` | **Local uniquement** | `fix(reports): strip trailing whitespace from ZAP XML report without altering data` |
| `7d90cce36` | **Local uniquement** | `docs(presentation): add finalization status and defense pack aligned with final scope` |
| *(à suivre)* | **Local uniquement** | Configs monitoring local/K8s, actualisation Build #25 & résultats live Grafana/Prometheus |

## 5. Prochaines actions
1. Prendre les captures d'écran de la checklist (`docs/presentation/04-demo-secours-et-checklist.md`) — notamment **Jenkins Build #25 SUCCESS**, **Prometheus `127.0.0.1:9090/targets` (UP)** et **Grafana `127.0.0.1:3001` (dashboard 3 panels)**.
2. Finaliser la correction Semgrep, puis effectuer le **push coordonné**.
3. (Optionnel, après la soutenance) Configurer une machine Podman rootful ou dédiée pour exécuter `kind create cluster --name juice` et `scripts/deploy.ps1` + `monitoring/k8s-monitoring.yaml`.
4. Corriger l'URL d'affichage `GithubProjectProperty` dans Jenkins (`config.xml`) si souhaité.
5. Ne pas redémarrer le conteneur arrêté `upbeat_taussig` (exposé sur `0.0.0.0:3000`).
