# Statut de finalisation DevSecOps — OWASP Juice Shop

*Dernière mise à jour : 2026-12-22*
*Branche de travail : `riham-security` (aucun `git push` ni merge effectué ; `.github/workflows/devsecops-ci.yml` et les fichiers Security Gate ne sont pas modifiés par l'agent)*

## Périmètre définitif retenu
Git, GitHub, GitHub Actions, Jenkins, Gitleaks, Semgrep, Njsscan, Hadolint, npm audit, Trivy (Filesystem, Config, Image), Postman, Newman, OWASP ZAP, Nuclei, Podman, Kubernetes, Kind, Terraform, Prometheus, Grafana, Discord et le Security Gate Python.

**Exclus définitivement** : Grype, Dockle, DefectDojo, SonarQube (remplacé par Semgrep), MScanner.

---

## 1. Fonctionnalités réellement testées et opérationnelles
- **Diagnostic & stockage** : espace disque **`13,77 Go` libres** sur `C:` ; tous les volumes (`jenkins_home`, `trivy-cache`, `nuclei-templates`) et conteneurs existants préservés (`upbeat_taussig` maintenu arrêté).
- **Outils officiels installés et vérifiés (SHA-256)** : `kind v0.33.0`, `Terraform v1.17.3`, `kubectl v1.36.1` (`C:\Users\MON PC\tools` dans `PATH`).
- **Jenkins Build #25 — `SUCCESS` complet** (`lastStableBuild = 25`, `lastSuccessfulBuild = 25`) :
  - Image construite : `localhost/juice-shop:ci-25-975883e02d02` (`1bcb8a5124d3`, non-root `USER 65532`), sauvée malgré un `ECONNRESET` transitoire grâce au retry dans `Dockerfile.devsecops`.
  - Trivy Image : **42 occurrences (35 HIGH, 7 CRITICAL), 39 CVE uniques**.
  - Newman API Tests : **32 assertions, 0 échec**.
  - OWASP ZAP Baseline : **3 alertes** (`CSP Header Not Set` Medium, `Cross-Domain Misconfiguration` Medium, `Modern Web Application` Informational).
  - Nuclei DAST (`tech,headers`) : **12 détections `info`**.
  - Artefacts archivés + **notification Discord envoyée**.
- **Image personnalisée V2 & archive** : `localhost/juice-shop:devsecops-v2` (`02bc251a2c2d`, user `65532`) active sur `127.0.0.1:3201` ; `juice-shop-v2.tar` (`345,65 Mo`) vérifié par SHA-256.
- **Monitoring Prometheus & Grafana (Podman local, réseau isolé `monitoring-net`)** :
  - Images officielles : `docker.io/prom/prometheus:v3.2.1` et `docker.io/grafana/grafana-oss:11.5.2`.
  - `promtool check config` : **SUCCESS** sur `monitoring/prometheus-k8s.yml` et `monitoring/prometheus-local.yml`.
  - `juice-shop-mon` (interne uniquement), `prometheus-local` (`127.0.0.1:9090`, target **`UP`**), `grafana-local` (`127.0.0.1:3001`, dashboard `dg82asynwq0aoe`).
  - **3 panels vérifiés via proxy Grafana → Prometheus** : `up = 1`, `process_resident_memory_bytes = 170 545 152` (~162,6 MiB), `rate(http_requests_count[5m]) = 0.02099 req/s` (`2XX`).
- **Validation Terraform** : `terraform init -backend=false` et `terraform validate` dans `terraform-kind/` : **Success!** (`hashicorp/kubernetes v2.38.0`).
- **Intégration des contributions des 5 membres** (provenance vérifiée, branches externes intactes) :
  - Riham (`riham-security`) : Jenkins, GitHub Actions (9 jobs), Discord, `Dockerfile.devsecops`, intégration globale.
  - Hiba (`origin/hiba-khmiri`, `f32cde8e7`) : Gitleaks, Semgrep, npm audit, Security Gate (11/11 tests OK ; correction Semgrep en cours par l'utilisatrice).
  - Fatima (`origin/fatimaEzahra`, `4663e6fe8`, `cff74ebb0`, `25acdfed7`) : Postman, Newman (`newman-report-safe.xml`, 31/31), ZAP (`2026-12-22-ZAP-Report-localhost.xml`, 146 espaces nettoyés, XML valide, 0 secret), Nuclei (`2026-12-22-Nuclei-Report.md`).
  - Loubna (`origin/loubna_douma`, `999b2717c`) : Trivy, `README-monitoring-scanners.md` (UTF-8 sans BOM), `monitoring/prometheus-k8s.yml`, `monitoring/grafana-dashboard-k8s.json` (Grype/Dockle exclus).
  - Zineb (`origin/zineb-amghar`, `6d6785324`) : `k8s/`, `terraform-kind/`, `scripts/deploy.ps1`, `scripts/cleanup.ps1` (adaptés à `devsecops-v2`, TAR SHA-256, port `3202:80`).
- **Sécurité `.gitignore`** : règles ajoutées pour `__pycache__/`, `*.py[cod]`, `**/.terraform/`, `*.tfstate*`, `*.tfvars*`, `*.tar`, `*.tar.gz`, `reports/`, `discord-payload.json`, `.env*`.
- **Étude d'intégration Jenkins × Security Gate GHA** : documentée dans `docs/presentation/06-integration-gha-jenkins.md` (sans modifier CI ni Security Gate).
- **Pack de soutenance 10 min** : complet dans `docs/presentation/01` à `06`.

## 2. Fonctionnalités bloquées (non testées en live)
- **Cluster Kind (`kind create cluster --name juice`)** :
  - Erreur : `running kind with rootless provider requires setting systemd property "Delegate=yes"`.
  - **Cause racine vérifiée dans la VM WSL2 `podman-machine-default`** :
    - `Rootful=false`, `CgroupVersion=v2`.
    - `/usr/share/containers/containers.conf.d/999-podman-machine-wsl-cgroupfs.conf` impose `[engine] cgroup_manager="cgroupfs"`.
    - Bien que `/etc/systemd/system/user@.service.d/delegate.conf` contienne `Delegate=memory pids cpu io`, **aucun contrôleur cgroup n'est délégué** dans `/sys/fs/cgroup/non-systemd/...` (`cgroup.controllers` vide pour `non-systemd`, `user@1000.service` et `app.slice`).
    - Même `podman --cgroup-manager=systemd info` retourne **`Manager=systemd Controllers=[]`**.
  - **Décision** : conformément à la consigne, la machine Podman n'a **pas** été réinitialisée ni basculée en rootful afin de préserver Jenkins, les conteneurs et tous les volumes.
  - **Options post-soutenance** (avec autorisation explicite) :
    - *Option A* : basculer la machine en rootful (`podman machine stop; podman machine set --rootful; podman machine start`) — *attention : les conteneurs/volumes rootless ne sont pas visibles en rootful*.
    - *Option B (plus sûre)* : créer une seconde machine Podman dédiée ou une distro WSL2 distincte avec `boot.systemd=true` pour Kind/Terraform/monitoring K8s.
- **Déploiement `terraform apply`, port-forward `127.0.0.1:3202:80` et monitoring in-cluster K8s** : bloqués par l'absence du cluster Kind (port `3202` libre ; `monitoring/k8s-monitoring.yaml` prêt et validé syntaxiquement).
- **Correction Semgrep CI** : en attente de la finalisation par l'utilisatrice (`M security-gate.py` et `e817f76d3` laissés intacts).

## 3. Commits locaux sur `riham-security` (non poussés depuis `975883e02`)
| Commit | Contenu |
|---|---|
| `e386b09d4` | Nettoyage espaces fin de ligne ZAP XML |
| `7d90cce36` | `docs/FINALIZATION-STATUS.md` et pack de présentation initial |
| `e817f76d3` | *(Utilisatrice)* `fix(ci): improve Semgrep exit code handling and scan diagnostics` |
| `dfc488a28` | Configs monitoring K8s et Podman local + provisioning Grafana |
| `5e068cf14` | Actualisation Build #25 `SUCCESS`, limite Kind `cgroupfs` et monitoring live |
| *(à suivre)* | Règles `.gitignore`, diagnostic cgroupfs définitif, proposition GHA-Jenkins et scénario 10 min |

## 4. Prochaines actions
1. Finaliser vos tests locaux sur `security-gate.py` (modifié localement, non touché par l'agent).
2. Prendre les captures d'écran de `docs/presentation/04-demo-secours-et-checklist.md`.
3. Effectuer le `git push origin riham-security` coordonné dès que vous êtes prête.
4. Ne jamais fusionner vers `master` ni redémarrer `upbeat_taussig` (`0.0.0.0:3000`).
