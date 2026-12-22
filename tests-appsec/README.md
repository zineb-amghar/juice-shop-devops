# Tests et sécurité applicative (Membre 3)

## 1. Objectif

Tester OWASP Juice Shop en fonctionnement (DAST) afin d'évaluer le comportement de ses API REST et de détecter d'éventuelles vulnérabilités applicatives.

L'objectif est également de préparer l'automatisation des tests de sécurité dans le pipeline DevSecOps.

## 2. Outils utilisés

- **Postman / Newman** : tests fonctionnels et automatisés des API REST.
- **OWASP ZAP** : analyse dynamique des vulnérabilités web (DAST).
- **Nuclei** : scanner complémentaire permettant de rechercher des vulnérabilités potentielles à l'aide de templates de sécurité. Il est utilisé dans le cadre des tests de sécurité applicative du projet.

## 3. Structure du dossier

- `postman/` : collections et environnement Postman.
- `zap/` : configuration et éléments liés à OWASP ZAP.
- `nuclei/` : éléments liés au scan Nuclei.
- `reports/` : rapports et captures d'écran des tests.
- `scripts/` : scripts d'exécution destinés à Jenkins.

## 4. Postman : tests des API REST

### 4.1 Objectif

Vérifier le fonctionnement des API REST de Juice Shop, notamment :

- L'accès à la liste des produits.
- L'authentification des utilisateurs.
- La récupération et la vérification du jeton JWT.
- L'accès au panier avec authentification.
- Le refus d'accès aux ressources protégées sans authentification.

### 4.2 Collection et environnement

Les fichiers utilisés sont :

- `postman/Juice Shop - Tests AppSec.postman_collection.json` : collection originale contenant les requêtes de test.
- `postman/Juice Shop Local.postman_environment.json` : environnement local.
- `postman/juice-shop-newman-safe.postman_collection.json` : copie destinée à l'exécution Newman, sans la requête d'ajout de produit au panier, qui avait retourné une erreur HTTP 500 lors d'un essai précédent.

### 4.3 Variables d'environnement

- `baseUrl` : adresse de l'application (`http://localhost:3000`).
- `token` : jeton JWT récupéré automatiquement après authentification.
- `basketId` : identifiant du panier de l'utilisateur de test.

### 4.4 Principales requêtes testées

| Requête | Objectif |
|---|---|
| POST Login | Authentification et récupération du JWT |
| GET Liste des produits | Vérification de la disponibilité de l'API |
| GET Produits sans authentification | Vérification de l'accès public |
| GET Produits avec authentification | Vérification de l'accès avec Bearer Token |
| GET Consulter le panier | Consultation du panier authentifié |
| GET Liste des questions de sécurité | Consultation des questions de sécurité |
| GET Vérifier le produit 1 | Consultation d'un produit précis |
| GET Vérifier le profil utilisateur | Vérification du profil connecté |
| GET Consulter le panier sans authentification | Vérification du refus d'accès (401) |

La collection contient également une requête de création de compte.

## 5. Newman : automatisation des tests

Newman a été installé afin d'exécuter automatiquement la collection Postman depuis PowerShell.

### 5.1 Commande d'exécution

```powershell
newman run "tests-appsec/postman/juice-shop-newman-safe.postman_collection.json" -e "tests-appsec/postman/Juice Shop Local.postman_environment.json"
```

### 5.2 Résultats obtenus

Lors de l'exécution documentée du 14/12/2026 :

| Indicateur | Résultat |
|---|---:|
| Requêtes exécutées | 10 |
| Assertions exécutées | 31 |
| Assertions échouées | 0 |
| Requêtes sans assertions | 0 |

**Remarque :** l'absence d'assertions échouées ne signifie pas que toutes les requêtes ont retourné un code HTTP 200. Certaines requêtes vérifient volontairement des réponses HTTP différentes, conformément au scénario de test.Quatre requêtes doivent encore être complétées par des assertions automatiques.

### 5.3 Rapports générés

Deux formats de rapports sécurisés ont été générés :

- `reports/newman/newman-report-safe.html` : rapport HTML consultable dans un navigateur.
- `reports/newman/newman-report-safe.xml` : rapport JUnit exploitable pour l'intégration avec Jenkins.

Les versions non sécurisées des rapports ne doivent pas être publiées, car elles contiennent des chaînes correspondant au format des jetons JWT.

## 6. Sécurité des données de test

Le jeton JWT est une donnée sensible. Il ne doit pas être publié dans GitHub ni exposé dans les captures d'écran ou les rapports partagés.

L'environnement et les rapports doivent être vérifiés avant leur commit afin d'éviter toute exposition de données sensibles.

## 7. Captures d'écran

Les captures d'écran des tests Postman et des résultats Newman sont conservées dans :

`reports/screenshots/`

## 8. État d'avancement

- [x] Configuration de Postman.
- [x] Création de la collection de tests API.
- [x] Tests d'authentification et de récupération du JWT.
- [x] Tests d'accès avec et sans authentification.
- [x] Installation de Newman.
- [x] Génération du rapport HTML Newman.
- [x] Génération du rapport JUnit XML.
- [x] Configuration du proxy OWASP ZAP.
- [x] Réalisation d'une analyse passive avec OWASP ZAP.
- [x] Génération du rapport HTML ZAP.
- [x] Installation de Nuclei.
- [x] Téléchargement des templates Nuclei.
- [x] Exécution d'un scan complémentaire avec Nuclei.
- [x] Documentation des résultats du scan Nuclei.
- [ ] Préparation des scripts pour l'intégration Jenkins.
- [x] Génération du rapport HTML ZAP.
- [x] Génération du rapport XML ZAP pour l'exploitation des résultats.

## 9. Intégration DevSecOps

Les commandes Newman et les rapports JUnit pourront être intégrés dans le pipeline Jenkins afin d'automatiser les tests API et de faciliter la consultation des résultats.

Les analyses OWASP ZAP et Nuclei pourront également être préparées pour une exécution automatisée, selon la configuration du pipeline et les décisions de l'équipe.

## 10. OWASP ZAP : analyse dynamique de sécurité (DAST)

### 10.1 Objectif

OWASP ZAP (Zed Attack Proxy) permet d'analyser l'application OWASP Juice Shop pendant son exécution afin d'identifier des problèmes potentiels de sécurité au niveau HTTP.

### 10.2 Configuration

- Outil : OWASP ZAP 2.17.1.
- Application cible : `http://localhost:3000`.
- Type d'analyse : Passive Scan.
- Rapport HTML : `reports/zap/2026-12-19-ZAP-Report-localhost.html`.
- Rapport XML : `reports/zap/2026-12-22-ZAP-Report-localhost.xml`.

### 10.3 Méthodologie

1. Démarrage de l'application Juice Shop.
2. Configuration du navigateur pour utiliser le proxy local de ZAP.
3. Navigation dans l'application afin de générer du trafic HTTP.
4. Analyse passive des requêtes et réponses observées.
5. Génération du rapport HTML limité au site `localhost:3000`.

### 10.4 Résultats principaux

Les alertes observées comprennent notamment :

- Content Security Policy (CSP) Header Not Set.
- Cross-Origin Resource Sharing (CORS) : configuration potentiellement permissive.
- Missing Anti-clickjacking Header.
- Session ID in URL Rewrite.
- Private IP Disclosure.
- Modern Web Application (alerte informative).

**Remarque :** les alertes détectées par ZAP sont des indicateurs nécessitant une vérification complémentaire. Elles ne constituent pas toutes des vulnérabilités confirmées. L'analyse a été réalisée en mode passif, sans Active Scan.

### 10.5 Limites

- Analyse passive uniquement.
- Aucun Active Scan effectué.
- Les alertes informatives et celles de faible confiance doivent être interprétées avec prudence.
- Les résultats concernant les domaines externes ne sont pas considérés comme des résultats de l'application cible.

### 10.6 Rapports

Les rapports détaillés sont disponibles dans :

- `reports/zap/2026-12-19-ZAP-Report-localhost.html` : rapport HTML.
- `reports/zap/2026-12-22-ZAP-Report-localhost.xml` : rapport XML destiné à l'exploitation des résultats.


## 11. Nuclei : scan complémentaire de sécurité

### 11.1 Objectif

Nuclei est un outil de scan de sécurité développé par ProjectDiscovery. Il utilise des templates pour rechercher des indicateurs de vulnérabilités connues et des mauvaises configurations sur une application.

### 11.2 Installation et configuration

- Outil : Nuclei v3.11.1.
- Système : Windows.
- Répertoire d'installation : `D:\Nuclei`.
- Répertoire des templates : `D:\Nuclei\templates`.
- Version des templates : v10.5.4.
- Application cible : `http://127.0.0.1:3000`.

Nuclei et ses templates ont été installés sur le disque D afin de limiter l'utilisation de l'espace disponible sur le disque système.

### 11.3 Méthodologie

1. Installation de Nuclei sur le disque D.
2. Téléchargement des templates officiels de ProjectDiscovery.
3. Vérification de la disponibilité de l'application Juice Shop.
4. Exécution du scan sur l'application locale.
5. Enregistrement des résultats dans un fichier texte.

Commande utilisée :

& "D:\Nuclei\nuclei.exe" -u http://127.0.0.1:3000 -jsonl -o "D:\Nuclei\nuclei-results.jsonl"

### 11.4 Résultats obtenus

| Indicateur | Résultat |
|---|---:|
| Version de Nuclei | v3.11.1 |
| Version des templates | v10.5.4 |
| Templates chargés et exécutés | 11 734 |
| Templates regroupés (clustering) | 2 778 |
| Connexions HTTP | 4 297 |
| Durée du scan | Environ 7 minutes |
| Correspondances détectées | 0 |

Le scan s'est terminé avec le message :

`Scan completed in 7m. 0 matches found.`

Le fichier JSONL est vide, car aucune correspondance n'a été détectée. Un rapport récapitulatif au format Markdown a été généré dans :

`reports/nuclei/2026-12-22-Nuclei-Report.md`

### 11.5 Interprétation et limites

Aucune correspondance n'a été détectée par les templates utilisés pendant cette analyse.

Ce résultat ne garantit pas l'absence de vulnérabilités dans l'application. Nuclei ne couvre pas tous les types de vulnérabilités et les résultats dépendent notamment des templates exécutés et du périmètre du scan.

Le fichier de sortie `nuclei-results.txt` a été créé, mais sa taille est de 0 octet, ce qui est cohérent avec l'absence de correspondances détectées.
L'absence de correspondances ne garantit pas l'absence de vulnérabilités. Les résultats sont limités aux templates exécutés et à la cible analysée.

Un avertissement concernant une syntaxe de protocole obsolète a été affiché. Trois ports locaux (9780, 5814 et 4040) étaient inaccessibles pendant le scan.

### 11.6 Rapport

Le résultat du scan est documenté dans ce README.

Le fichier de sortie vide n'est pas conservé comme rapport de vulnérabilités. Les informations relatives à l'exécution et aux résultats sont présentées dans cette section.

---

**Fin de la documentation du rôle M3 – Tests et sécurité applicative.**