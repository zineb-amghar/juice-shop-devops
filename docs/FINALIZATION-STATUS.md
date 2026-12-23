
# Statut de finalisation — OWASP Juice Shop DevSecOps

Dernière mise à jour : 22 décembre 2026
Branche collective : integration-final

## 1. Intégration collective

Les contributions des cinq membres sont réunies dans une branche
d'intégration locale, sans fusion vers master.

| Membre | Contribution | Commit |
|---|---|---|
| Riham | CI/CD, automatisation et remédiation V4 | 0fd0ad233 |
| Hiba | SAST, SCA et Security Gate | 2d439b033 |
| Fatima | Tests API et DAST | 468a1a085 |
| Loubna | Trivy et monitoring | 405e983e7 |
| Zineb | Infrastructure et déploiement | 6367dc285 |

88 fichiers complémentaires intégrés.

## 2. Périmètre technique

- Git et GitHub
- GitHub Actions
- Jenkins
- Gitleaks
- Semgrep
- Njsscan
- Hadolint
- npm audit
- Trivy FS, Config et Image
- Postman et Newman
- OWASP ZAP
- Nuclei
- Podman
- Kind et Kubernetes
- Terraform
- Prometheus et Grafana
- Discord
- Security Gate Python

Outils exclus : Grype, Dockle, DefectDojo, SonarQube et MScanner.

## 3. Validation CI/CD

Résultats obtenus sur la branche riham-security :

| Composant | Résultat |
|---|---|
| GitHub Actions | 9/9 jobs SUCCESS |
| Jenkins Build 28 | SUCCESS |
| Security Gate | 12/12 tests unitaires réussis |
| Décision de promotion | Autorisée |
| Newman | 32/32 assertions réussies |
| OWASP ZAP | 59 PASS, 3 WARN, 0 FAIL |
| Nuclei | 12 résultats informatifs |
| Discord | Notification envoyée |

Les builds 26 et 27 ont démontré le blocage de la promotion
lorsque le Security Gate échoue.

Le build 28 a démontré le succès après remédiation.

La validation de la branche integration-final reste à effectuer.

## 4. Remédiation V4

Corrections réalisées :

- tar : version 8.1.12
- domutils : version 4.1.2
- CycloneDX npm : version 7.0.1
- Génération du SBOM
- Exécution non-root avec UID 65532

### Résultats Trivy Image

| Sévérité | V2 | V4 |
|---|---:|---:|
| HIGH | 35 | 15 |
| CRITICAL | 7 | 6 |
| Total | 42 | 21 |

Réduction observée : 50 %.

La base Trivy a pu évoluer entre les analyses.

### Résultats npm audit

Nombre d'avis distincts avant remédiation : 79.
Nombre d'avis distincts après remédiation : 35.

Réduction observée : 55,7 %.

Aucun nouvel avis HIGH ou CRITICAL bloquant après correction,
selon la baseline et les règles du Security Gate.

### Validation fonctionnelle

- Application V4 accessible.
- API Products accessible.
- SQLite fonctionnel.
- Newman : 32 assertions réussies.
- Catalogue des 118 challenges conservé.

Tous les challenges n'ont pas été testés individuellement.

## 5. Infrastructure

Deux machines Podman distinctes :

- podman-machine-default : CI/CD et tests.
- podman-k8s : infrastructure Kubernetes.

Cluster Kind : juice.
Contexte Kubernetes : kind-juice.
Namespace applicatif : juice-shop.
Namespace monitoring : monitoring.

Terraform a permis de déployer la version V2 avec succès.

La migration Kubernetes vers V4 est validée le 23 décembre 2026. Terraform confirme No changes et Newman valide 32/32 assertions.

## 6. Monitoring

Monitoring Podman local et Kubernetes validés sur V2.

Prometheus collecte les métriques de Juice Shop.

Grafana présente trois indicateurs principaux :

- Disponibilité de l'application.
- Consommation mémoire.
- Taux de requêtes HTTP.

Le monitoring V4 est validé : Prometheus UP, Grafana opérationnel avec UID fixe juice-shop-k8s.

## 7. Interfaces locales

| Service | Port |
|---|---:|
| Jenkins | 8080 |
| Juice Shop V4 Podman | 3204 |
| Juice Shop Kubernetes | 3202 |
| Prometheus Podman | 9090 |
| Grafana Podman | 3001 |
| Prometheus Kubernetes | 9091 |
| Grafana Kubernetes | 3003 |

Les interfaces sont réservées à un environnement local.

## 8. Limitations

- Juice Shop reste volontairement vulnérable.
- La baseline initiale reste INITIAL_UNREVIEWED.
- Le Security Gate ne couvre pas tous les scanners.
- Les résultats informatifs et erreurs Nuclei doivent être interprétés.
- La compatibilité exhaustive des dépendances reste à vérifier.
- Le déploiement Kubernetes reste manuel.
- Poll SCM Jenkins est temporairement suspendu.
- Les port-forwards nécessitent des processus actifs.
- Aucun déploiement en production.

## 9. Checklist finale

- [x] Intégration des cinq membres
- [x] Automatisation des analyses
- [x] Security Gate Python
- [x] Validation du blocage de promotion
- [x] Remédiation V4
- [x] Validation GitHub Actions sur riham-security
- [x] Validation Jenkins Build 28
- [x] Déploiement Kubernetes V2
- [x] Monitoring Prometheus et Grafana V2
- [x] README collectif
- [ ] Audit des secrets et des captures
- [x] Migration Kubernetes V4
- [x] Validation monitoring V4
- [ ] Validation GitHub Actions integration-final
- [ ] Validation Jenkins integration-final
- [ ] Fusion vers master après accord du groupe
- [ ] Rapport final
- [ ] Présentation et démonstration

## Validation technique du 23/12/2026

- GitHub Actions integration-final : Run 23 SUCCESS (9/9 jobs).
- Kubernetes V4 : Running, Newman 32/32 assertions.
- Terraform : configuration valide, No changes.
- Archive V4 : SHA-256 verified.
- Prometheus : target UP.
- Grafana : UID fixe juice-shop-k8s, trois panneaux operationnels.
- Scripts PowerShell : 0 erreur de syntaxe.
- Confidentialite : controles automatiques effectues, inspection visuelle a confirmer.
- Jenkins collectif : validation finale en attente.
- Le deploiement Kubernetes reste manuel et local.
- Le script deploy.ps1 actualise reste a tester de bout en bout.
