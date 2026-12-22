# Outils retenus et résultats vérifiés

## 1. Tableau des outils (périmètre définitif)
| Catégorie | Outil | Rôle principal | État actuel |
|---|---|---|---|
| SCM / Hébergement | Git & GitHub | Versioning, branches par membre | Opérationnel |
| CI (Cloud) | GitHub Actions | 9 jobs automatisés + Security Gate | Opérationnel (Workflow #17 : 8/8 scanners SUCCESS, Gate bloque `tar` `1253684`) |
| CI/CD (Local) | Jenkins | Pipeline conteneurisée, artefacts, Discord, Gate GHA | Opérationnel (**Build #25 SUCCESS** ; **Build #26 & #27** : 4/4 scans OK + blocage Gate GHA + Discord) |
| Secrets | Gitleaks | Détection de secrets (fichiers + historique Git) | Opérationnel dans GHA (Workflow #17 SUCCESS) |
| SAST | Semgrep | Analyse statique du code (`p/security-audit`) | Opérationnel dans GHA (Workflow #17 SUCCESS ; diagnostics `e817f76d3` prêts) |
| SAST | Njsscan | Analyse statique Node.js & templates | Opérationnel dans GHA (Workflow #17 SUCCESS) |
| Lint Docker | Hadolint | Analyse `Dockerfile` & `Dockerfile.devsecops` | Validé localement + GHA |
| SCA | npm audit | Audit des dépendances (`--package-lock-only`) | Opérationnel (détecte `1253684` / `GHSA-9239-v992-p74f` sur `tar`) |
| Scan FS / IaC / Image | Trivy | Vulnérabilités FS/Image et IaC/Docker | Validé localement + GHA + Jenkins |
| Gate | Security Gate Python | Blocage des régressions vs baseline + affichage ID | Validé (**12/12 tests unitaires OK**) |
| API / Tests | Postman & Newman | Tests API + JUnit XML | Validé (32/32 Jenkins, 31/31 Fatima) |
| DAST | OWASP ZAP | Scan baseline HTTP passif | Validé (Jenkins + XML Fatima) |
| DAST | Nuclei | Scan par templates | Validé (Jenkins + rapport Fatima) |
| Conteneurs | Podman | Exécution locale, build V2, réseaux isolés | Opérationnel |
| Orchestration | Kubernetes & Kind | Manifestes `k8s/` + cluster Kind/Podman | **Opérationnel** (`podman-k8s-root`, `kind-juice` Ready `v1.37.0`, Juice Shop `1/1` sur `127.0.0.1:3202`) |
| IaC | Terraform | `terraform-kind/` | **Opérationnel** (`Terraform v1.17.3`, `3 added, 0 changed, 0 destroyed`) |
| Monitoring | Prometheus & Grafana | Scraping `/metrics` + 3 panels réels | **Opérationnel K8s ET local** (`9091`/`3003` K8s + `9090`/`3001` Podman secours) |
| Alertes | Discord | Notifications SUCCESS/FAILURE + Gate GHA | Opérationnel |

> **Outils hors périmètre définitif** : Grype, Dockle, DefectDojo, SonarQube (remplacé par Semgrep), MScanner.

## 2. Résultats réellement obtenus (occurrences vs uniques)
| Outil / Source | Périmètre | Résultat exact vérifié | Remarque méthodologique |
|---|---|---|---|
| **GHA Workflow #16 (`f338488bd`)** | 9 jobs | 7 SUCCESS, **Semgrep FAILURE** (code 2), Security Gate `skipped` | Diagnostic renforcé dans `e817f76d3` |
| **GHA Workflow #18 (`97f29f449`)** | 9 jobs | **8/8 scanners SUCCESS** (dont Semgrep), **Security Gate FAILURE** | Blocage **volontaire** (`security-gate-result` 356B vs 342B) |
| **GHA Workflow #17 (`975883e02`)** | 9 jobs | **8/8 scanners SUCCESS** (dont Semgrep), **Security Gate FAILURE** | Blocage **volontaire** de politique (artifact HTTP 401 sans auth) |
| **Jenkins Build #26 (`97f29f449`)** | Pipeline complète | **Gate `BLOCKED`**, Trivy **42 (35/7)**, Newman **32/32**, ZAP **3**, Nuclei **12 `info`**, **`Decision de promotion` : `FAILURE`**, **Discord envoyé** | **9/9 artefacts archivés** — preuve complète du couplage GHA → Jenkins |
| **npm audit local (confirmation #17)** | `package-lock.json` | **33 packages vulnérables** (6 critical, 12 high, 13 moderate, 2 low) | **1 nouvel avis High** vs baseline : **`1253684`** (`GHSA-9239-v992-p74f`, `tar` `6.2.1` et `7.5.24`) |
| **Security Gate (tests unitaires)** | `security-gate-tests/` | **12/12 OK** (`0.118s`) | Inclut nouveau test d'affichage trié des Advisory ID |
| **Security Gate (baseline)** | `security-gate-baseline.json` | 74 Gitleaks, 5 Semgrep, 74 advisories npm | Statut `INITIAL_UNREVIEWED` (non modifiée) |
| **`check-gha-security-gate.ps1`** | 4 scénarios live | **BLOCKED (1)**, **SUCCESS (0)**, **UNAVAILABLE (2)**, **TIMEOUT (1)** | Testé en conditions réelles sur `api.github.com` |
| **Trivy Image (Jenkins Build #25)** | `ci-25-975883e02d02` | **42 occurrences** (35 HIGH, 7 CRITICAL), **39 CVE uniques** | Build #25 `SUCCESS` (`1bcb8a5124d3`, user `65532`) |
| **Trivy Image (Jenkins Build #21)** | Build #21 | **61 occurrences** (51 HIGH, 10 CRITICAL) | Archive historique Build #21 |
| **Trivy FS (manuel)** | `package-lock.json` | **42 occurrences** (35 HIGH, 7 CRITICAL), **39 CVE uniques** | Même périmètre npm |
| **Trivy Config — `k8s/`** | Manifestes K8s | **10 échecs** (2 HIGH, 3 MEDIUM, 5 LOW), **211 réussis** | Local (`trivy-config-k8s.json`) |
| **Trivy Config — `terraform-kind/`** | Infra Kind locale | **0 échec**, **51 réussis** | Propre |
| **Trivy Config — `terraform/`** | Terraform générique | **17 échecs** (4 CRITICAL, 4 HIGH, 1 MEDIUM, 8 LOW), **72 réussis** | Non déployé |
| **Trivy Config — `Dockerfile.devsecops`** | Image custom | **2 échecs** (1 MEDIUM `DS-0001`, 1 LOW `DS-0026`), **25 réussis** | Local |
| **Hadolint — `Dockerfile` officiel** | `Dockerfile` | **11 alertes** (1 warning, 10 info) | Local |
| **Hadolint — `Dockerfile.devsecops`** | Image custom | **1 alerte** (1 warning `DL3007` tag `:latest`) | Local |
| **Newman (Jenkins Build #25 / Fatima)** | Collections safe | **32/32** (Jenkins) ; **31/31** (Fatima) | Jetons masqués dans le XML Fatima |
| **OWASP ZAP (Jenkins Build #25 / Fatima)** | Baseline / Passif | **3 alertes** (Jenkins) ; **8 alertes** (Fatima XML) | XML nettoyé (146 lignes), 0 secret |
| **Nuclei (Jenkins Build #25 / Fatima)** | `tech,headers` / complet | **12 `info`** (Jenkins) ; **0 match** / 11 734 templates (Fatima) | Réseau interne Podman en CI |
| **Terraform apply (`terraform-kind/`)** | `kind-juice` (`podman-k8s-root`) | **`3 added, 0 changed, 0 destroyed`** | Namespace `juice-shop`, Deployment `devsecops-v2` (`1/1`), Service `:80` |
| **Juice Shop K8s (`127.0.0.1:3202`)** | `svc/juice-shop:80` | **HTTP 200** (`/`, `/api/Products`, `/metrics`) | Probes readiness/liveness actives, non-root `65532` |
| **Prometheus K8s (`127.0.0.1:9091`)** | `juice-shop.juice-shop.svc.cluster.local:80/metrics` | **Target `UP`** (`lastError=''`) | Namespace `monitoring`, `1/1 Running` |
| **Grafana K8s (`127.0.0.1:3003`)** | Dashboard `eg82il8oycmpsd` (0 erreur BOM) | **3/3 panels réels OK** (`up=1`, RSS `157 683 712`, rate `0.1754 req/s`) | BOM UTF-8 retiré de `grafana-dashboard-k8s.json` et `prometheus-k8s.yml` |
| **Prometheus Podman (`127.0.0.1:9090`)** | `juice-shop-mon:3000/metrics` | **Target `UP`** (`up = 1`), `promtool` OK | Secours local conservé |
| **Grafana Podman (`127.0.0.1:3001`)** | Dashboard `dg82asynwq0aoe` | **3/3 panels vérifiés** (`up = 1`, RSS, `rate(http_requests_count[5m])`) | Secours local conservé |

> Ne jamais additionner les détections de plusieurs outils comme s'il s'agissait de vulnérabilités toutes distinctes.
