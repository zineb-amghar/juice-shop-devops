# Synthèse du projet DevSecOps — OWASP Juice Shop

## Objectif
Mettre en œuvre une chaîne DevSecOps académique autour de **OWASP Juice Shop** sans corriger les vulnérabilités intentionnelles de l'application, afin de :
- Détecter automatiquement les secrets, failles statiques (SAST), dépendances vulnérables (SCA), erreurs de configuration IaC/Docker et vulnérabilités dynamiques (DAST).
- Bloquer les régressions de sécurité grâce à un **Security Gate Python** basé sur une baseline (`INITIAL_UNREVIEWED`), avec affichage des identifiants des nouveaux avis High/Critical.
- Coupler **Jenkins** au résultat exact du **Security Gate GitHub Actions** du même commit SHA (via API REST GitHub `check-runs`).
- Construire une image conteneur durcie distroless exécutée en non-root (UID `65532`).
- Automatiser les tests fonctionnels/sécurité et les alertes Discord via Jenkins.
- Préparer le déploiement Kubernetes local (Kind + Podman + Terraform) et assurer la supervision réelle Prometheus + Grafana.

## Périmètre définitif des outils
Git, GitHub, GitHub Actions, Jenkins, Gitleaks, Semgrep, Njsscan, Hadolint, npm audit, Trivy (Filesystem, Config, Image), Postman, Newman, OWASP ZAP, Nuclei, Podman, Kubernetes, Kind, Terraform, Prometheus, Grafana, Discord et le Security Gate Python.

> **Hors périmètre définitif** : Grype, Dockle, DefectDojo, SonarQube (remplacé par Semgrep) et MScanner (abandonné).

## Centralisation des rapports
- GitHub Actions Artifacts (14 jours) et `GITHUB_STEP_SUMMARY`.
- Jenkins Artifacts (archivage + fingerprinting) et JUnit.
- Rapports structurés JSON, HTML, XML et JSONL.
- Notifications Discord (SUCCESS / FAILURE + statut Security Gate GHA + décision promotion).
- Synthèse Markdown dans `docs/presentation/`.

## Répartition du travail (5 étudiantes)
| Membre | Branche Git | Responsabilités |
|---|---|---|
| **Riham Radif** | `riham-security` | Jenkins, GitHub Actions (9 jobs), intégration Jenkins × Security Gate GHA, Discord, `Dockerfile.devsecops`, automatisation des scans et intégration globale |
| **Hiba Khmiri** | `hiba-khmiri` | Gitleaks, Semgrep, npm audit, Security Gate Python et tests unitaires |
| **Fatima Ezahra Benaicha** | `fatimaEzahra` | Postman, Newman, OWASP ZAP et Nuclei (collections et rapports AppSec) |
| **Loubna Douma** | `loubna_douma` | Trivy, configurations Prometheus et Grafana |
| **Zineb Amghar** | `zineb-amghar` | Podman, Kubernetes, Kind, Terraform, `scripts/deploy.ps1` / `cleanup.ps1` (et captures V2 sur `origin/zineb-amghar`, commit `c90ada0f8`) |
