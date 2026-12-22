# Intégration implémentée : Jenkins × Security Gate GitHub Actions

> **Statut : implémenté, testé localement (4/4 scénarios) ET validé en direct dans Jenkins Build #26 (`97f29f449`).**

## Architecture réelle
- **Script** : `scripts/check-gha-security-gate.ps1`
- **Stages `Jenkinsfile`** :
  1. `Verification du code source` : `checkout scm`, calcul `env.SOURCE_REVISION`, stash de `scripts/check-gha-security-gate.ps1`.
  2. `Verification Security Gate GitHub Actions` (agent `windows-podman`) : interroge l'API REST GitHub pour le **même commit SHA** :
     `GET https://api.github.com/repos/zineb-amghar/juice-shop-devops/commits/${SOURCE_REVISION}/check-runs`
  3. Stages d'analyses locales isolées (conservées pour démonstration) : `Construction image personnalisee`, `Analyse de securite Trivy`, `Tests API Newman`, `OWASP ZAP Baseline`, `Analyse DAST Nuclei`.
  4. `Decision de promotion` : autorise la suite **uniquement** si `SECURITY_GATE_STATUS == 'SUCCESS'` et `PROMOTION_ALLOWED == 'true'`. Sinon, interrompt le build avec `error(...)` (statut Jenkins `FAILURE`).
  5. `post { always }` : envoie la notification Discord contenant le commit court, le statut global, **`Security Gate GHA`** et **`Promotion`**.

## Codes de sortie et règles de sécurité
- **Aucun nouvel credential obligatoire** sur un dépôt public (lecture seule non authentifiée testée OK depuis Windows et le conteneur Jenkins). Optionnel : `GITHUB_TOKEN` lu uniquement depuis l'environnement, jamais journalisé.
- **Polling borné** : timeout `900s`, intervalle `20s`. Un résultat `completed` non-`success` stoppe immédiatement l'attente.
- **Fail-closed strict** : `absent`, `pending`, `skipped`, `cancelled`, `failure`, `timed_out` ou API inaccessible → **jamais `SUCCESS`**.
- Codes de sortie du script : `0` = `SUCCESS` (`promotionAllowed=true`), `1` = `BLOCKED` (`promotionAllowed=false`), `2` = `UNAVAILABLE` (`promotionAllowed=false`).
- Rapport JSON archivé dans Jenkins : `reports/gha-security-gate.json`.
- **Aucune dépendance au plugin `pipeline-utility-steps` ni à `JsonSlurperClassic`** : lecture JSON réalisée côté PowerShell.

## Résultats des tests locaux (réels)
| Scénario | Commande / cible | Résultat | Code de sortie |
|---|---|---|---|
| **BLOCKED (réel)** | SHA `975883e02`, check `Security Gate` (`completed/failure`) | `BLOCKED`, `Promotion: BLOQUEE` | `1` |
| **SUCCESS (réel)** | SHA `975883e02`, check `Hadolint Dockerfile Security Scan` (`completed/success`) | `SUCCESS`, `Promotion: AUTORISEE` | `0` |
| **UNAVAILABLE** | `https://127.0.0.1:1` | `UNAVAILABLE`, `Promotion: BLOQUEE` | `2` |
| **MISSING / TIMEOUT** | Check inexistant, timeout `1s` | `BLOCKED (missing/timeout)`, `Promotion: BLOQUEE` | `1` |

## Validation en direct — Jenkins Build #26 (`97f29f449eeb77c5825b0efc2a0f6598cf1efde2`)
- `Verification Security Gate GitHub Actions` : **`BLOCKED`** (`status=completed conclusion=failure`, `promotionAllowed=false`), rapport archivé (`reports/gha-security-gate.json`).
- Analyses locales isolées exécutées jusqu'au bout : Build image `ci-26-97f29f449eeb` (`USER 65532`), Trivy **42 (35 HIGH, 7 CRITICAL)**, Newman **32/32**, ZAP **3 alertes**, Nuclei **12 `info`**.
- `Decision de promotion` : `ERROR: Promotion/deploiement bloque : Security Gate GitHub Actions = BLOCKED pour 97f29f449eeb77c5825b0efc2a0f6598cf1efde2` → statut Jenkins **`FAILURE`** volontaire.
- **9/9 artefacts archivés** et **`Notification Discord envoyee`**.

## Limites connues
- Le quota non authentifié GitHub REST API est de 60 requêtes/heure/IP (un `polling` à 20s pendant 15 min consomme jusqu'à 45 requêtes ; un token `checks:read` dans Jenkins Credentials est recommandé si les builds deviennent fréquents ou si le dépôt passe en privé).
- Le téléchargement direct des *artifacts* GitHub Actions (`zip`) requiert un token (HTTP `401` sans authentification) ; l'endpoint `check-runs` suffit pour la décision du gate.
