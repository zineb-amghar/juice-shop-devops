# Proposition d'intégration : Jenkins × Security Gate GitHub Actions

> **Statut : étude / proposition d'architecture uniquement.** Non implémentée et non testée à ce stade (le workflow `.github/workflows/devsecops-ci.yml` et les fichiers Security Gate n'ont pas été modifiés).

## Problème actuel
Aujourd'hui, **GitHub Actions** (9 jobs + Security Gate) et **Jenkins** (build d'image custom + Trivy Image + Newman + ZAP + Nuclei + Discord) s'exécutent **en parallèle** sur la branche `riham-security`. Jenkins ne vérifie pas encore que le **Security Gate GitHub Actions** a réussi pour le même commit SHA avant de lancer ses étapes lourdes.

## Solution recommandée (zéro nouvel outil, zéro nouveau service)
Ajouter un stage initial facultatif dans le `Jenkinsfile` : `stage('Verification Security Gate GitHub Actions')`, juste après `checkout scm` :

1. Lire le SHA exact du commit dans Jenkins : `env.SOURCE_REVISION = git rev-parse HEAD`.
2. Interroger l'API REST publique de GitHub (dépôt public, lecture seule, aucun secret supplémentaire requis en lecture) :
   `GET https://api.github.com/repos/zineb-amghar/juice-shop-devops/commits/${SOURCE_REVISION}/check-runs`
3. Vérifier avec `jq` ou `python3` / PowerShell :
   - Présence du check-run nommé `Security Gate`.
   - Si `status != "completed"` : attendre en boucle bornée (ex. `sleep 20`, timeout 15 minutes).
   - Si `conclusion != "success"` : interrompre le pipeline (`error("Security Gate GitHub Actions en echec pour ${SOURCE_REVISION}")`) et déclencher la notification Discord `FAILURE`.
   - En cas d'indisponibilité réseau ou de limite d'API (`HTTP 403/429`) : échouer de manière explicite (fail-closed) ou exiger un paramètre manuel documenté `ALLOW_GATE_BYPASS` (faux par défaut) pour ne jamais masquer un échec.

## Exemple de logique PowerShell (pour référence future — non activé)
```powershell
$sha = $env:SOURCE_REVISION
$url = "https://api.github.com/repos/zineb-amghar/juice-shop-devops/commits/$sha/check-runs"
$headers = @{ "Accept" = "application/vnd.github+json"; "User-Agent" = "Jenkins-DevSecOps" }
$resp = Invoke-RestMethod -Uri $url -Headers $headers -TimeoutSec 15
$gate = $resp.check_runs | Where-Object { $_.name -eq "Security Gate" } | Select-Object -First 1
if (-not $gate -or $gate.status -ne "completed" -or $gate.conclusion -ne "success") {
    throw "Security Gate non valide pour $sha (status=$($gate.status), conclusion=$($gate.conclusion))"
}
```

## Avantages et limites
- **Avantages** : aucun nouvel outil, aucun nouveau service, aucun credential obligatoire pour un dépôt public, respect strict de la séparation des responsabilités et du même SHA de commit.
- **Limites** : dépendance réseau à `api.github.com` et quota non authentifié (60 requêtes/heure/IP) ; si le dépôt passe en privé, un token en lecture seule (`checks:read`) sera nécessaire dans Jenkins Credentials.
