# Questions probables du professeur et réponses

### 1. Pourquoi ne pas avoir corrigé les vulnérabilités d'OWASP Juice Shop ?
Parce que Juice Shop est une application volontairement vulnérable utilisée comme cible académique. L'objectif du projet est de **détecter, mesurer et empêcher les régressions**, pas de supprimer les vulnérabilités pédagogiques.

### 2. Quelle est la différence entre votre Security Gate et un simple « exit 1 » des scanners ?
Sur une application déjà vulnérable, un `exit 1` direct bloquerait 100 % des builds. Notre Security Gate Python compare chaque scan (Gitleaks, Semgrep, npm audit) à une **baseline** versionnée : il bloque uniquement les **nouveaux** secrets, les **nouveaux** findings Semgrep, les **nouveaux** advisories npm High/Critical et les **augmentations de sévérité**. La baseline porte le statut explicite `INITIAL_UNREVIEWED` pour indiquer qu'elle n'est pas encore formellement approuvée.

### 3. Pourquoi 42 occurrences Trivy mais seulement 39 CVE uniques ?
Une même CVE peut affecter plusieurs paquets ou occurrences distinctes dans l'arborescence de dépendances. Nous distinguons toujours les **occurrences** (42), les **identifiants CVE uniques** (39), les **alertes DAST** et les **erreurs techniques de scanner**.

### 4. Qu'apporte votre image personnalisée `Dockerfile.devsecops` ?
- Construction **multi-stage** (`node:24` pour builder, puis `gcr.io/distroless/nodejs24-debian13` pour le runtime).
- Exécution en utilisateur **non-root** (`USER 65532`), surface d'attaque réduite (pas de shell `sh`/`id` dans le runtime).
- Hadolint passe de **11 alertes** (`Dockerfile` officiel) à **1 seul warning** (`DL3007` tag `:latest`).
- Trivy Image descend de **61 occurrences** (51 HIGH, 10 CRITICAL sur le build CI 21) à **42 occurrences** (35 HIGH, 7 CRITICAL sur `devsecops-v2`).

### 5. GitHub Actions et Jenkins sont-ils chaînés séquentiellement ?
Non. Actuellement, ils s'exécutent en parallèle sur le même dépôt (`riham-security`) : GitHub Actions assure les contrôles rapides (secrets, SAST, SCA, Hadolint, Trivy FS/Config, Security Gate) et Jenkins assure le build d'image, Trivy Image, Newman, ZAP, Nuclei et les alertes Discord. Une intégration future consisterait à faire vérifier par Jenkins le statut du job Security Gate GitHub Actions pour le même SHA de commit avant d'autoriser le build/déploiement.

### 6. Pourquoi les conteneurs ZAP et Nuclei utilisent-ils `--internal` ?
Pour isoler complètement la cible Juice Shop et le scanner sur un réseau Podman éphémère sans accès Internet ni exposition sur l'hôte, réduisant les risques d'exposition accidentelle et de trafic externe.

### 7. Quelle erreur avez-vous corrigée dans la configuration Prometheus/Grafana ?
Deux erreurs réelles auraient bloqué le monitoring :
- La cible Prometheus pointait vers `juice-shop-service.default.svc.cluster.local:3000` alors que le service réel est `juice-shop.juice-shop.svc.cluster.local:80`.
- Le panel Grafana interrogeait `http_requests_total`, alors que l'endpoint `/metrics` réel de Juice Shop expose `http_requests_count`.

### 8. Pourquoi avoir écarté SonarQube, MScanner, Grype, Dockle et DefectDojo ?
Pour garder un périmètre réaliste, maîtrisé et compatible avec l'espace disque disponible (~16 Go libres) : Semgrep couvre l'analyse SAST à la place de SonarQube ; Trivy couvre FS, Config et Image sans dupliquer avec Grype/Dockle ; MScanner a été abandonné ; la centralisation des rapports s'appuie sur GitHub Actions Artifacts, Jenkins Artifacts, JUnit et les rapports JSON/HTML/XML sans installer DefectDojo.

### 9. Que faire des anciens conteneurs comme `upbeat_taussig` ?
Il est arrêté et n'a pas été redémarré car il exposait Juice Shop sur toutes les interfaces (`0.0.0.0:3000`). Tous les conteneurs actifs écoutent exclusivement sur `127.0.0.1`.

### 10. Quelle erreur avez-vous rencontrée dans Jenkins et comment l'avez-vous corrigée ?
- **Build 22** : timeout réseau vers GitHub port 443 lors du checkout SCM, suivi de `MissingContextVariableException: hudson.FilePath` dans `post { always }` car aucun workspace n'était alloué. Corrigé avec `skipDefaultCheckout(true)`, `retry(3)` sur `checkout scm` et un fallback sur le nœud `built-in` pour Discord.
- **Builds 23–24** : `ECONNRESET` et `esbuild ETXTBSY` dans `npm ci --include=dev` lors du build Podman. Corrigé dans `Dockerfile.devsecops` avec `npm_config_fetch_retries=5`, `--foreground-scripts` et une tentative de reprise.
