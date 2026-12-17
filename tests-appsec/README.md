# Tests et sécurité applicative (Membre 3)

## 1. Objectif

Tester OWASP Juice Shop en fonctionnement (DAST) afin d'évaluer le comportement de ses API REST et de détecter d'éventuelles vulnérabilités applicatives.

## 2. Outils utilisés

- **Postman / Newman** : tests fonctionnels et automatisés des API REST.
- **OWASP ZAP** : analyse dynamique des vulnérabilités web.
- **Nuclei** : scanner complémentaire envisagé comme alternative à MScan (outil initialement proposé, à confirmer avec l'enseignant).

## 3. Structure du dossier

- `postman/` : collections et environnement Postman.
- `zap/` : configuration et scripts OWASP ZAP.
- `nuclei/` : templates et configuration Nuclei.
- `reports/` : rapports et captures d'écran.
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
| Assertions exécutées | 17 |
| Assertions échouées | 0 |
| Requêtes sans assertions | 4 |

**Remarque :** l'absence d'assertions échouées ne signifie pas que toutes les requêtes ont retourné un code HTTP 200. La requête de création de compte a notamment retourné HTTP 400 lors d'un essai. La requête d'ajout au panier a été exclue de la copie Newman après avoir retourné HTTP 500, tout en restant conservée dans la collection originale.

Quatre requêtes doivent encore être complétées par des assertions automatiques.

### 5.3 Rapports générés

Deux formats de rapports sécurisés ont été générés :

- `reports/newman/newman-report-safe.html` : rapport HTML consultable dans un navigateur.
- `reports/newman/newman-report-safe.xml` : rapport JUnit exploitable pour l'intégration avec Jenkins.

Les versions non sécurisées des rapports ne doivent pas être publiées, car elles contiennent des chaînes correspondant au format des jetons JWT.

## 6. Sécurité des données de test

Le jeton JWT est une donnée sensible. Il ne doit pas être publié dans GitHub ni exposé dans les captures d'écran ou les rapports partagés. L'environnement et les rapports doivent être vérifiés avant leur commit.

## 7. Captures d'écran

Les captures d'écran des tests Postman et des résultats Newman sont conservées dans :

`reports/screenshots/`

## 8. État d'avancement

- [x] Configuration de Postman.
- [x] Création de la collection de tests API.
- [x] Tests d'authentification et de récupération du JWT.
- [x] Tests d'accès avec et sans authentification.
- [x] Installation de Newman.
- [x] Génération du rapport HTML.
- [x] Génération du rapport JUnit XML.
- [ ] Compléter les assertions des requêtes restantes.
- [x] Configuration du proxy OWASP ZAP.
- [x] Réalisation d'une analyse passive avec OWASP ZAP.
- [x] Génération du rapport HTML ZAP.
- [ ] Configurer Nuclei après confirmation de l'enseignant.
- [ ] Préparer les scripts pour l'intégration Jenkins.

## 9. Intégration DevSecOps

Les commandes Newman et les rapports JUnit pourront être intégrés dans le pipeline Jenkins afin d'automatiser les tests API et de faciliter la consultation des résultats.

## 10. OWASP ZAP : analyse dynamique de sécurité (DAST)

### 10.1 Objectif

OWASP ZAP (Zed Attack Proxy) permet d'analyser l'application OWASP Juice Shop pendant son exécution afin d'identifier des problèmes potentiels de sécurité au niveau HTTP.

### 10.2 Configuration

- Outil : OWASP ZAP 2.17.1.
- Application cible : `http://localhost:3000`.
- Type d'analyse : Passive Scan.
- Rapport HTML : `reports/zap/2026-12-17-ZAP-Report-localhost.html`.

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

### 10.6 Rapport

Le rapport détaillé est disponible dans :

`reports/zap/2026-12-17-ZAP-Report-localhost.html`
