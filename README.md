
# OWASP Juice Shop — DevSecOps Project

## 1. Présentation du projet

Ce projet académique consiste à mettre en place une chaîne DevSecOps
autour d'OWASP Juice Shop, une application web volontairement vulnérable.

L'objectif est d'intégrer la sécurité dans le cycle de développement,
depuis l'analyse du code source jusqu'au déploiement et à la supervision
de l'application.

## 2. Objectifs

- Automatiser les analyses de sécurité.
- Détecter les secrets et les vulnérabilités du code.
- Analyser les dépendances et les images de conteneurs.
- Automatiser les tests fonctionnels et dynamiques.
- Mettre en place un Security Gate.
- Déployer l'application dans Kubernetes avec Terraform.
- Superviser l'application avec Prometheus et Grafana.
- Centraliser les rapports et les notifications.

## 3. Équipe et contributions

| Membre | Responsabilités |
|---|---|
| Riham Radif | CI/CD, Jenkins, GitHub Actions, Discord, intégration et remédiation |
| Hiba | SAST, SCA, qualité du code et Security Gate Python |
| Fatima Ezzahra | Postman, Newman, OWASP ZAP et Nuclei |
| Loubna | Trivy, Prometheus et Grafana |
| Zineb Amghar | Podman, Kind, Kubernetes et Terraform |

## 4. Architecture DevSecOps

```mermaid
flowchart TD
    A[Git et GitHub] --> B[GitHub Actions]
    A --> C[Jenkins]

    B --> D[Gitleaks]
    B --> E[Semgrep et Njsscan]
    B --> F[npm audit]
    B --> G[Hadolint]
    B --> H[Trivy FS et Config]

    D --> I[Security Gate Python]
    E --> I
    F --> I

    C --> J[Build Podman]
    J --> K[Trivy Image]
    K --> L[Newman]
    L --> M[OWASP ZAP]
    M --> N[Nuclei]

    I --> O{Decision de promotion}
    N --> O
    O -->|Failure| P[Blocage et Discord]
    O -->|Success| Q[Promotion autorisee]
    Q --> R[Rapports et Discord]
    Q -.->|Deploiement manuel| S[Terraform et Kind]
    S --> T[Kubernetes]
    T --> U[Prometheus]
    U --> V[Grafana]
```

## 5. Technologies utilisées

| Technologie | Fonction |
|---|---|
| Git / GitHub | Gestion des versions et collaboration |
| GitHub Actions | Intégration continue |
| Jenkins | Orchestration du pipeline |
| Gitleaks | Détection des secrets |
| Semgrep | Analyse statique SAST |
| Njsscan | Analyse de sécurité JavaScript |
| Hadolint | Analyse des Dockerfiles |
| npm audit | Analyse des dépendances SCA |
| Trivy | Analyse des fichiers, configurations et images |
| Postman / Newman | Tests automatisés des API |
| OWASP ZAP | Analyse dynamique DAST |
| Nuclei | Détection par templates |
| Podman | Construction et exécution des conteneurs |
| Kind / Kubernetes | Orchestration locale |
| Terraform | Infrastructure as Code |
| Prometheus | Collecte des métriques |
| Grafana | Visualisation des métriques |
| Discord | Notifications |
| Python | Security Gate personnalisé |

## 6. Organisation du dépôt

```text
juice-shop-devops/
├── .github/workflows/
│   └── devsecops-ci.yml
├── Jenkinsfile
├── Dockerfile.devsecops
├── security-gate.py
├── security-gate-baseline.json
├── tests-appsec/
├── monitoring/
├── k8s/
├── terraform-kind/
├── scripts/
├── screenshots/
├── screens/
├── docs/
│   ├── captures/
│   ├── evidence/
│   └── presentation/
├── package.json
├── package-lock.json
└── README.md
```

## 7. Security Gate

Le Security Gate compare les résultats des analyses avec une baseline
de référence.

Il bloque la promotion en cas de nouveaux secrets détectés, de nouvelles
alertes Semgrep ou de nouvelles vulnérabilités npm HIGH ou CRITICAL,
selon les règles implémentées.

Jenkins vérifie également le résultat du Security Gate GitHub Actions
pour le même commit avant d'autoriser la promotion.

Les autres scanners fournissent des rapports complémentaires.

La baseline initiale contient des vulnérabilités historiques qui restent
à examiner. Un pipeline réussi ne signifie donc pas une absence totale
de vulnérabilités.

## 8. Résultats de validation

Résultats obtenus sur la branche riham-security avant la validation
de la branche collective integration-final.

| Indicateur | Résultat |
|---|---|
| GitHub Actions | 9/9 jobs réussis |
| Jenkins Build #28 | SUCCESS |
| Security Gate | 12/12 tests unitaires réussis |
| Newman | 32/32 assertions réussies |
| OWASP ZAP | 59 PASS, 3 WARN, 0 FAIL |
| Nuclei | 12 résultats informatifs |
| Notifications Discord | Validées |
| Kubernetes V4 | Déploiement validé |
| Prometheus | Cible UP |
| Grafana | 3 panneaux validés |

## 9. Remédiation des vulnérabilités

La version V4 intègre les corrections suivantes :

- Mise à jour de tar vers 8.1.12.
- Mise à jour de domutils vers 4.1.2.
- Mise à jour de CycloneDX npm vers 7.0.1.
- Conservation des fonctionnalités pédagogiques de Juice Shop.
- Génération d'un SBOM CycloneDX.
- Exécution du conteneur avec un utilisateur non-root.

### Comparaison Trivy Image

| Indicateur | V2 | V4 |
|---|---:|---:|
| HIGH | 35 | 15 |
| CRITICAL | 7 | 6 |
| Total | 42 | 21 |

La réduction observée est de 50 % sur les occurrences HIGH et CRITICAL.

La base de vulnérabilités Trivy a pu évoluer entre les deux analyses.

Les tests Newman ont confirmé 32 assertions réussies après remédiation.
La compatibilité exhaustive de tous les challenges n'a pas été testée.

## 10. Environnement local

Deux machines Podman permettent de séparer les activités CI/CD
et l'environnement Kubernetes.

- podman-machine-default : Jenkins et conteneurs de test.
- podman-k8s : cluster Kubernetes Kind.

### Prérequis

- Git
- Podman
- PowerShell
- Node.js
- Python
- Jenkins
- Kind
- kubectl
- Terraform

### Vérification du cluster existant

```powershell
podman machine list
kubectl --context kind-juice get nodes
kubectl --context kind-juice get pods -n juice-shop
kubectl --context kind-juice get pods -n monitoring
```

Le déploiement Kubernetes V4 est validé.
La migration locale vers V4 est réussie : Terraform ne détecte aucun changement et Newman valide 32 assertions sur 32.

Les ressources Juice Shop sont gérées par Terraform.
Il ne faut pas appliquer simultanément les manifests Kubernetes
équivalents sur les mêmes ressources.

## 11. Interfaces de démonstration

| Service | Adresse locale |
|---|---|
| Jenkins | http://127.0.0.1:8080 |
| Juice Shop V4 - Podman | http://127.0.0.1:3204 |
| Juice Shop - Kubernetes | http://127.0.0.1:3202 |
| Prometheus - Podman | http://127.0.0.1:9090 |
| Grafana - Podman | http://127.0.0.1:3001 |
| Prometheus - Kubernetes | http://127.0.0.1:9091 |
| Grafana - Kubernetes | http://127.0.0.1:3003/d/juice-shop-k8s/juice-shop-kubernetes-monitoring |

Ces adresses sont accessibles uniquement depuis la machine locale
lorsque les services et les port-forwards correspondants sont actifs.

## 12. Documentation technique

- [Qualité du code](docs/code-quality.md)
- [Gitleaks](docs/gitleaks.md)
- [Semgrep](docs/semgrep.md)
- [npm audit](docs/npm-audit.md)
- [Tests AppSec](tests-appsec/README.md)
- [Trivy et monitoring](docs/monitoring-trivy.md)
- [Prometheus](docs/prometheus.md)
- [Grafana](docs/grafana.md)
- [Podman](docs/README-podman.md)
- [Kubernetes et Terraform](docs/README-kubernetes-terraform.md)
- [Preuves historiques Trivy](docs/evidence/loubna/trivy/)
- [Documentation de soutenance](docs/presentation/)

Les rapports historiques correspondent à différentes étapes du projet.
Ils ne représentent pas nécessairement l'état de la version V4.

## 13. Sécurité et limitations

- Juice Shop reste volontairement vulnérable.
- Aucun déploiement public ou en production.
- Les identifiants et webhooks ne doivent jamais être versionnés.
- Les archives d'images et états Terraform restent hors Git.
- La promotion est contrôlée par Jenkins et le Security Gate.
- Le déploiement Kubernetes est manuel et distinct du pipeline CI.
- La validation collective reste nécessaire avant la fusion vers master.

## 14. Conclusion

Ce projet démontre l'intégration de la sécurité dans une chaîne DevOps
collaborative, depuis le développement jusqu'à la supervision.

Il permet de détecter les vulnérabilités, de contrôler les régressions,
d'automatiser les tests et d'améliorer progressivement la sécurité
de l'application.

## 15. Références et licence

- [OWASP Juice Shop](https://owasp.org/www-project-juice-shop/)
- [Projet source officiel](https://github.com/juice-shop/juice-shop)
- [Podman](https://podman.io/)
- [Kubernetes](https://kubernetes.io/)
- [Terraform](https://developer.hashicorp.com/terraform)
- [Jenkins](https://www.jenkins.io/)
- [Trivy](https://trivy.dev/)

Ce projet académique est basé sur OWASP Juice Shop.

Copyright © Bjoern Kimminich et les contributeurs OWASP Juice Shop.

Licence originale : [MIT](LICENSE).
