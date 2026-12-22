# Questions probables du professeur et réponses

### 1. Pourquoi ne pas avoir corrigé les vulnérabilités d'OWASP Juice Shop ?
Parce que Juice Shop est une application volontairement vulnérable utilisée comme cible académique. L'objectif du projet est de **détecter, mesurer et empêcher les régressions**, pas de supprimer les vulnérabilités pédagogiques.

### 2. Quelle est la différence entre votre Security Gate et un simple « exit 1 » des scanners ?
Sur une application déjà vulnérable, un `exit 1` direct bloquerait 100 % des builds. Notre Security Gate Python compare chaque scan (Gitleaks, Semgrep, npm audit) à une **baseline** versionnée (`INITIAL_UNREVIEWED`) : il bloque uniquement les **nouveaux** secrets, les **nouveaux** findings Semgrep, les **nouveaux** advisories npm High/Critical et les **augmentations de sévérité**, et affiche explicitement les identifiants des nouveaux avis (`Advisory ID: 1253684`).

### 3. Pourquoi le Workflow #17 est-il rouge alors que les 8 scanners sont verts ?
Parce que le **Security Gate a fonctionné exactement comme prévu** ! Il a détecté un **nouvel avis npm High** absent de la baseline : **`1253684`** (`GHSA-9239-v992-p74f`, `node-tar: Denial of service via unbounded memory allocation`, versions `tar 6.2.1` et `7.5.24`). Nous n'avons ni modifié la baseline ni lancé `npm audit fix`.

### 4. Comment expliquez-vous l'échec Semgrep du Workflow #16 ?
Dans le Workflow #16 (`f338488bd`), Semgrep a retourné un code de sortie `2` (ce qui a sauté le Security Gate). Le commit `e817f76d3` améliore le diagnostic (affichage du code de sortie, validation JSON et résumé des erreurs sans masquer l'échec). Sur le Workflow #17 (`975883e02`), les **8 scanners dont Semgrep ont réussi**.

### 5. Comment Jenkins respecte-t-il désormais le Security Gate GitHub Actions ?
Jenkins exécute `scripts/check-gha-security-gate.ps1` sur le **même commit SHA** que celui extrait par `checkout scm`. Le script interroge `GET /repos/zineb-amghar/juice-shop-devops/commits/{sha}/check-runs` avec une boucle d'attente bornée (timeout 15 min) : un résultat `absent`, `pending`, `skipped`, `cancelled`, `failure` ou une indisponibilité GitHub ne sont **jamais** considérés comme un succès. Les analyses locales isolées continuent de s'exécuter pour la démonstration, mais la stage finale `Decision de promotion` **bloque toute promotion/déploiement** si le gate n'est pas `completed/success`.

### 6. Pourquoi 42 occurrences Trivy mais seulement 39 CVE uniques ?
Une même CVE peut affecter plusieurs paquets ou occurrences distinctes dans l'arborescence. Nous distinguons toujours **occurrences** (42), **CVE uniques** (39), **alertes DAST** et **erreurs techniques de scanner**.

### 7. Qu'apporte l'image personnalisée `Dockerfile.devsecops` ?
Construction multi-stage (`node:24` → `gcr.io/distroless/nodejs24-debian13`), utilisateur **non-root `65532`**, Hadolint ramené de **11 alertes à 1 seul warning** (`DL3007`), et Trivy Image ramené de **61 occurrences (51 HIGH, 10 CRITICAL)** sur Build #21 à **42 occurrences (35 HIGH, 7 CRITICAL)** sur Build #25.

### 8. Pourquoi avoir écarté SonarQube, MScanner, Grype, Dockle et DefectDojo ?
Pour garder un périmètre réaliste, maîtrisé et compatible avec l'espace disque disponible (~13,8 Go libres) : Semgrep remplace SonarQube, Trivy couvre FS/Config/Image sans dupliquer Grype/Dockle, MScanner a été abandonné, et la centralisation repose sur GitHub Actions Artifacts, Jenkins Artifacts, JUnit et les rapports JSON/HTML/XML sans DefectDojo.

### 9. Quelle erreur avez-vous corrigée dans Prometheus / Grafana ?
- La cible Prometheus pointait vers `juice-shop-service.default.svc.cluster.local:3000` alors que le service réel est `juice-shop.juice-shop.svc.cluster.local:80`.
- Le panel Grafana interrogeait `http_requests_total`, alors que `/metrics` expose `http_requests_count`.

### 10. Comment avez-vous résolu le blocage Kind / cgroupfs sans risquer Jenkins ?
La VM `podman-machine-default` tourne en mode rootless avec `cgroup_manager="cgroupfs"` (`Controllers=[]`), ce qui empêche Kind de créer le cluster. Nous avons créé une **seconde machine Podman rootful isolée** (`podman-k8s`, 2 vCPU, 3 Go RAM) dédiée exclusivement à Kind, Terraform et au monitoring Kubernetes, en laissant `podman-machine-default` comme connexion par défaut (`Default=true`). Jenkins, ses volumes (`jenkins_home`, `trivy-cache`, `nuclei-templates`) et le monitoring local de secours (`9090`/`3001`) n'ont jamais été perturbés. Nous avons également corrigé un **BOM UTF-8** hérité de Windows dans `monitoring/grafana-dashboard-k8s.json` et `monitoring/prometheus-k8s.yml` qui empêchait Grafana de charger le dashboard provisionné.
