# Statut de finalisation DevSecOps — OWASP Juice Shop

*Dernière mise à jour : 2026-12-22*
*Branche de travail : `riham-security` (aucun push ni merge vers `master`)*

## Périmètre définitif retenu
Git, GitHub, GitHub Actions, Jenkins, Gitleaks, Semgrep, Njsscan, Hadolint, npm audit, Trivy (Filesystem, Config, Image), Postman, Newman, OWASP ZAP, Nuclei, Podman, Kubernetes, Kind, Terraform, Prometheus, Grafana, Discord et le Security Gate Python.

**Exclus définitivement** : Grype, Dockle, DefectDojo, SonarQube (remplacé par Semgrep), MScanner.

---

## 1. Ressources système et état Podman
- **Disque `C:`** : **`13,78 Go` libres** / `223,99 Go` utilisés.
- **RAM** : **`31,73 Go` total**, **`9,40 Go` libres**.
- **Machines Podman** : 1 seule machine (`podman-machine-default`, WSL2, `Rootful=false`, 4 CPUs, 2 GiB RAM, 100 GiB virtuel).
- **Conteneurs préservés** (tous liés à `127.0.0.1` ou internes) : `jenkins` (`8080`), `juice-shop-local` (`3000`), `juice-shop-custom-test` (`3200`), `juice-shop-v2-test` (`3201`), `juice-shop-mon` (interne `monitoring-net`), `prometheus-local` (`9090`), `grafana-local` (`3001`). `upbeat_taussig` reste arrêté.
- **Volumes préservés** : `jenkins_home`, `trivy-cache`, `nuclei-templates`.

## 2. Fonctionnalités validées et opérationnelles
- **GitHub Actions Workflows #16 et #17 analysés** :
  - **#16 (`f338488bd`)** : 7 scanners `SUCCESS`, Semgrep `FAILURE` (code 2), Security Gate `skipped`. Diagnostic amélioré dans `e817f76d3` (conservé).
  - **#17 (`975883e02`)** : **8/8 scanners `SUCCESS`** (dont Semgrep!), **Security Gate `FAILURE` volontaire** selon la politique.
  - Confirmation locale via `npm audit --package-lock-only --json` (le téléchargement direct d'artifact GitHub retourne HTTP `401` sans auth) : **1 nouvel avis High** absent de la baseline `INITIAL_UNREVIEWED` : **`1253684`** (`GHSA-9239-v992-p74f`, `node-tar`), versions présentes dans `package-lock.json` : `node_modules/sqlite3/node_modules/tar` (`6.2.1`) et `node_modules/tar` (`7.5.24`).
- **Security Gate Python finalisé** :
  - Modification locale conservée (`Advisory ID: <id>` affiché pour chaque nouvel avis High/Critical).
  - Nouveau test unitaire ajouté (`test_failure_prints_sorted_new_advisory_ids`) : **12/12 tests unitaires OK** (`0.118s`).
  - Baseline `INITIAL_UNREVIEWED` non modifiée ; aucun secret affiché.
- **Intégration réelle Jenkins × Security Gate GitHub Actions** :
  - `scripts/check-gha-security-gate.ps1` + intégration dans `Jenkinsfile` (sans plugin additionnel ni nouveau credential).
  - **4/4 scénarios testés en direct** : `BLOCKED (1)`, `SUCCESS (0)`, `UNAVAILABLE (2)`, `MISSING/TIMEOUT (1)`.
  - Les analyses locales isolées (Trivy Image, Newman, ZAP, Nuclei) continuent de s'exécuter, mais `Decision de promotion` bloque toute promotion si le gate n'est pas `completed/success`.
  - Notification Discord enrichie avec Commit SHA, `Security Gate GHA` et `Promotion`.
- **Jenkins Build #25 (`SUCCESS`)** : image `ci-25-975883e02d02` (`1bcb8a5124d3`, user `65532`), Trivy **42 (35 HIGH, 7 CRITICAL) / 39 CVE uniques**, Newman **32/32**, ZAP **3 alertes**, Nuclei **12 `info`**, artefacts archivés, Discord envoyé.
- **Monitoring live Prometheus & Grafana (Podman)** : cible `UP`, `up = 1`, `process_resident_memory_bytes = 170 545 152` (~162,6 MiB), `rate(http_requests_count[5m]) = 0.02099 req/s`.
- **Outils Kubernetes / Terraform prêts** : `kind v0.33.0`, `Terraform v1.17.3`, `kubectl v1.36.1`, `terraform validate` OK, `promtool check config` OK (K8s + local).
- **`.gitignore` vérifié et corrigé** : `/reports/` ancré à la racine afin de ne pas ignorer `tests-appsec/reports/`.
- **Contributions des 5 membres vérifiées** (note : Zineb a ajouté des captures V2 sur `origin/zineb-amghar`, commit `c90ada0f8`, sans modification de notre branche).
- **Pack de soutenance 10 min** : `docs/presentation/01` à `06` tous actualisés.

## 3. Tâches en attente de votre autorisation
1. **Création d'une seconde machine Podman dédiée à Kubernetes** (sans toucher à `podman-machine-default`, Jenkins ni ses volumes) pour résoudre le blocage `cgroupfs` rootless WSL2. *Disque libre : `13,78 Go` (une VM dédiée + image Kind consommera ~3 à 5 Go).*
2. **Push Git coordonné** (`git push origin riham-security`) des commits locaux listés ci-dessous, puis vérification en direct des nouvelles exécutions GitHub Actions et Jenkins.

## 4. Commits locaux en attente sur `riham-security`
*(Voir la liste exacte dans le bilan final avant push.)*
