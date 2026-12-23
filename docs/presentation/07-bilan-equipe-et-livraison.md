
# Bilan de livraison finale — Équipe et soutenance

Projet académique : OWASP Juice Shop DevSecOps
Date de soutenance : 24 décembre 2026
Branche collective : integration-final

## 1. Contributions des membres

| Membre | Branche | Contributions |
|---|---|---|
| Riham Radif | riham-security | Jenkins, GitHub Actions, Discord, automatisation, intégration collective, remédiation V4 |
| Hiba Khmiri | hiba-khmiri | Gitleaks, Semgrep, npm audit, Security Gate Python |
| Fatima Ezahra Benaicha | fatimaEzahra | Postman, Newman, OWASP ZAP, Nuclei |
| Loubna Douma | loubna_douma | Trivy, Prometheus, Grafana |
| Zineb Amghar | zineb-amghar | Podman, Kind, Kubernetes, Terraform, scripts de déploiement |

## 2. Intégration collective

Les contributions complémentaires ont été intégrées
dans la branche locale integration-final.

| Contribution | Commit | Fichiers |
|---|---|---:|
| Hiba | 2d439b033 | 22 |
| Fatima | 468a1a085 | 24 |
| Loubna | 405e983e7 | 19 |
| Zineb | 6367dc285 | 23 |
| README collectif | 6ee2f0efe | 2 |

Total des fichiers complémentaires récupérés : 88.

Les configurations techniques adaptées ont été conservées.

## 3. Résultats techniques

Résultats validés avant et apres integration collective :

- GitHub Actions : 9/9 jobs réussis.
- Jenkins Build 28 : SUCCESS.
- Security Gate : 12/12 tests unitaires réussis.
- Newman : 32/32 assertions réussies.
- ZAP : 59 PASS, 3 WARN, 0 FAIL.
- Nuclei : 12 résultats informatifs.
- Discord : notifications SUCCESS et FAILURE validées.
- Kubernetes V4 : déploiement réussi.
- Prometheus : cible UP.
- Grafana : trois panneaux opérationnels.

Les résultats historiques des membres peuvent différer
des résultats obtenus dans le pipeline intégré.

## 4. Démonstration du Security Gate

### Avant remédiation

Les builds Jenkins 26 et 27 ont démontré le blocage
de la promotion en présence de nouvelles vulnérabilités
bloquantes détectées par GitHub Actions.

### Après remédiation

Le build Jenkins 28 a réussi après :

- Mise à jour de tar vers 8.1.12.
- Mise à jour de domutils vers 4.1.2.
- Mise à jour de CycloneDX npm vers 7.0.1.

La baseline de sécurité n'a pas été assouplie.

## 5. Comparaison avant et après remédiation

| Indicateur | V2 | V4 |
|---|---:|---:|
| Trivy HIGH | 35 | 15 |
| Trivy CRITICAL | 7 | 6 |
| Total | 42 | 21 |

Réduction observée : 50 %.

Les bases de vulnérabilités peuvent avoir évolué
entre les deux analyses.

Nombre d'avis npm distincts : 79 avant et 35 après.

Réduction observée : 55,7 %.

Les 32 assertions Newman réussissent après remédiation.

Le catalogue des 118 challenges est conservé,
sans validation individuelle exhaustive.

## 6. Interfaces de démonstration

| Service | URL |
|---|---|
| Jenkins | http://127.0.0.1:8080 |
| Juice Shop officiel | http://127.0.0.1:3000 |
| Juice Shop V1 | http://127.0.0.1:3200 |
| Juice Shop V2 | http://127.0.0.1:3201 |
| Juice Shop V3 | http://127.0.0.1:3203 |
| Juice Shop V4 | http://127.0.0.1:3204 |
| Juice Shop Kubernetes | http://127.0.0.1:3202 |
| Prometheus Podman | http://127.0.0.1:9090 |
| Grafana Podman | http://127.0.0.1:3001 |
| Prometheus Kubernetes | http://127.0.0.1:9091 |
| Grafana Kubernetes | http://127.0.0.1:3003/d/juice-shop-k8s/juice-shop-kubernetes-monitoring |

Le déploiement Kubernetes actuel utilise V4.
La migration V4 est validée : Terraform No changes, Newman 32/32, Prometheus UP et Grafana avec UID fixe juice-shop-k8s.

## 7. Gestion des déclenchements Jenkins

Poll SCM est temporairement suspendu pour éviter
les constructions inutiles pendant la finalisation.

Après validation collective, réactiver depuis Jenkins :

1. Ouvrir Juice-Shop-DevSecOps.
2. Cliquer sur Configurer.
3. Accéder aux déclencheurs du build.
4. Activer Poll SCM.
5. Saisir H/2 * * * *.
6. Enregistrer.

Ne pas restaurer une ancienne configuration XML complète,
car cela pourrait écraser les nouvelles configurations.

## 8. Captures nécessaires pour la soutenance

- [ ] Branches GitHub des cinq membres.
- [ ] Historique des commits d'intégration.
- [ ] GitHub Actions : Security Gate bloqué avant correction.
- [ ] GitHub Actions : 9/9 jobs verts après correction.
- [ ] Jenkins Build 26 ou 27 : promotion bloquée.
- [ ] Jenkins Build 28 : promotion autorisée.
- [ ] Artefacts Jenkins.
- [ ] Notifications Discord.
- [ ] Security Gate : 12 tests unitaires réussis.
- [ ] Comparaison Trivy V2 et V4.
- [ ] Rapport Newman : 32 assertions réussies.
- [ ] Rapport ZAP.
- [ ] Rapport Nuclei.
- [ ] Deux machines Podman.
- [ ] Cluster Kind et pods Kubernetes.
- [ ] Déploiement Terraform.
- [ ] Application Juice Shop.
- [ ] Prometheus : cible UP.
- [ ] Grafana : trois panneaux opérationnels.

Masquer les secrets, jetons et identifiants sensibles
avant toute publication des captures.

## 9. Limitations et précautions

- Application volontairement vulnérable.
- Aucun déploiement public.
- Baseline initiale INITIAL_UNREVIEWED.
- Security Gate limité aux analyses intégrées.
- Déploiement Kubernetes manuel.
- Validation collective CI/CD encore nécessaire.
- Fusion vers master soumise à l'accord du groupe.

## 10. Outils exclus

Grype, Dockle, DefectDojo, SonarQube et MScanner
ne font pas partie du périmètre final.
