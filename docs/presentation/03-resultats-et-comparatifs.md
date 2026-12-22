# Outils retenus et résultats vérifiés

## 1. Tableau des outils (périmètre définitif)
| Catégorie | Outil | Rôle principal | État actuel |
|---|---|---|---|
| SCM / Hébergement | Git & GitHub | Versioning, branches par membre, historique | Opérationnel |
| CI (Cloud) | GitHub Actions | 9 jobs automatisés + Security Gate | Configuré (push récent effectué) |
| CI/CD (Local) | Jenkins | Pipeline conteneurisée, artefacts, Discord | Opérationnel (**Build #25 SUCCESS**, Discord envoyé) |
| Secrets | Gitleaks | Détection de secrets (fichiers + historique Git) | Intégré dans GitHub Actions |
| SAST | Semgrep | Analyse statique du code (`p/security-audit`) | Intégré (correction prévue côté CI) |
| SAST | Njsscan | Analyse statique Node.js & templates | Intégré dans GitHub Actions |
| Lint Docker | Hadolint | Analyse bonnes pratiques `Dockerfile` & `Dockerfile.devsecops` | Validé localement + CI |
| SCA | npm audit | Audit des dépendances Node.js (`--package-lock-only`) | Intégré dans GitHub Actions |
| Scan FS / IaC / Image | Trivy | Vulnérabilités FS/Image et misconfigurations IaC/Docker | Validé localement + CI + Jenkins |
| Gate | Security Gate Python | Blocage des régressions vs baseline | Validé (11/11 tests unitaires OK) |
| API / Tests | Postman & Newman | Tests fonctionnels & sécurité API (JUnit XML) | Validé (32/32 Jenkins, 31/31 Fatima) |
| DAST | OWASP ZAP | Scan baseline HTTP passif | Validé (Jenkins + rapport XML Fatima) |
| DAST | Nuclei | Scan par templates (tech/headers en CI, complet en manuel) | Validé (Jenkins + rapport Fatima) |
| Conteneurs | Podman | Exécution locale, build image custom, réseaux internes | Opérationnel |
| Orchestration | Kubernetes & Kind | Manifestes `k8s/` + cluster Kind/Podman | `kind v0.33.0` installé ; bloqué par `cgroup_manager="cgroupfs"` (WSL2 rootless) |
| IaC | Terraform | Provisioning namespace/deployment/service (`terraform-kind/`) | `Terraform v1.17.3` installé, `terraform validate` OK (apply bloqué sans Kind) |
| Monitoring | Prometheus & Grafana | Scraping `/metrics` + dashboard 3 indicateurs | **Opérationnel localement** (`127.0.0.1:9090` UP, `127.0.0.1:3001` 3 panels vérifiés) |
| Alertes | Discord | Notifications SUCCESS / FAILURE | Testé et opérationnel |

> **Outils hors périmètre** : Grype, Dockle, DefectDojo, SonarQube (remplacé par Semgrep), MScanner.

## 2. Résultats réellement obtenus (distinction occurrences vs uniques)
| Outil / Source | Périmètre | Résultat exact vérifié | Remarque méthodologique |
|---|---|---|---|
| **Security Gate (tests unitaires)** | `security-gate-tests/` | **11/11 OK** (`0.090s`) | Tests de non-régression locaux |
| **Security Gate (baseline)** | `security-gate-baseline.json` | 74 fingerprints Gitleaks, 5 Semgrep, 74 advisories npm (6 critical, 41 high, 26 moderate, 1 low) | Statut `INITIAL_UNREVIEWED` (non approuvés) |
| **Trivy Image (Jenkins Build #25)** | Image CI `ci-25-975883e02d02` | **42 occurrences** (35 HIGH, 7 CRITICAL), **39 CVE uniques** | Build #25 SUCCESS (`1bcb8a5124d3`, user `65532`) |
| **Trivy Image (Jenkins Build #21)** | Image CI Build 21 | **61 occurrences** (51 HIGH, 10 CRITICAL) | Ancienne archive Jenkins Build 21 |
| **Trivy Image v2 (manuel)** | `localhost/juice-shop:devsecops-v2` | **42 occurrences** (35 HIGH, 7 CRITICAL), **39 CVE uniques** | Image `02bc251a2c2d`, user `65532` |
| **Trivy Filesystem (manuel)** | `package-lock.json` | **42 occurrences** (35 HIGH, 7 CRITICAL), **39 CVE uniques** | Dépendances applicatives |
| **Trivy Config — `k8s/`** | Manifestes Kubernetes | **10 échecs** (2 HIGH, 3 MEDIUM, 5 LOW), **211 contrôles réussis** | Local (`trivy-config-k8s.json`) |
| **Trivy Config — `terraform-kind/`** | Infra Kind locale | **0 échec**, **51 contrôles réussis** | Propre |
| **Trivy Config — `terraform/`** | Terraform générique | **17 échecs** (4 CRITICAL, 4 HIGH, 1 MEDIUM, 8 LOW), **72 réussis** | Non déployé |
| **Trivy Config — `Dockerfile.devsecops`** | Image personnalisée | **2 échecs** (1 MEDIUM `DS-0001`, 1 LOW `DS-0026`), **25 réussis** | Avant & après ajout retry npm |
| **Hadolint — `Dockerfile` officiel** | `Dockerfile` | **11 alertes** (1 warning, 10 info) | Local (`hadolint-report.json`) |
| **Hadolint — `Dockerfile.devsecops`** | Image personnalisée | **1 alerte** (1 warning `DL3007` tag `:latest`) | Réduit de 2 à 1 après adaptation `RUN` |
| **Newman (Jenkins Build #25 & #21)** | `juice-shop-newman-safe` | **32 assertions, 0 échec** | Conteneur isolé `127.0.0.1:3100` |
| **Newman (Fatima)** | `newman-report-safe.xml` | **31 tests, 0 échec** | Jetons masqués (`[REDACTED_JWT]`) |
| **OWASP ZAP (Jenkins Build #25, #21 & local)** | Baseline HTTP | **3 types d'alertes** (2 Medium, 1 Informational; 5 occurrences chacune) | CSP manquant, CORS, Modern Web App |
| **OWASP ZAP (Fatima XML)** | Scan passif `localhost:3000` | **8 types d'alertes** (4 Moyen, 3 Faible, 1 Info) | Rapport XML importé et nettoyé |
| **Nuclei (Jenkins Build #25, #21 & local)** | Tags `tech,headers` | **12 détections** (`info`: 12) | Réseau interne Podman |
| **Nuclei (Fatima)** | Complet (11 734 templates) | **0 correspondance** | Durée ~7 min, `2026-12-22-Nuclei-Report.md` |
| **Prometheus (`127.0.0.1:9090`)** | `juice-shop-mon:3000/metrics` | **Target `UP`** (`up = 1`, `promtool` OK sur config K8s et locale) | RSS `170 545 152` octets (~162,6 MiB) |
| **Grafana (`127.0.0.1:3001`)** | Proxy Prometheus → dashboard | **3 panels vérifiés** (`up = 1`, RSS memory, rate `2XX ≈ 0.021 req/s`) | Dashboard `dg82asynwq0aoe` provisionné |

> **Important** : ne jamais additionner les détections de plusieurs outils comme s'il s'agissait de vulnérabilités distinctes (ex. Trivy FS et Trivy Image détectent les mêmes CVE npm).
