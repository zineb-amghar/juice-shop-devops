# Tests et sécurité applicative (Membre 3)

## Objectif
Tester OWASP Juice Shop en fonctionnement (DAST) avec Postman, OWASP ZAP et un troisième scanner.

## Outils
- Postman / Newman : tests des API REST
- OWASP ZAP : détection des vulnérabilités web
- Nuclei (en attente de confirmation du professeur pour MScan)

## Structure
- postman/ : collection et environnement
- zap/ : configuration et scripts ZAP
- nuclei/ : templates et configuration
- reports/ : rapports générés
- scripts/ : scripts d'exécution pour Jenkins

## Statut
En cours : mise en place de l'environnement.

## Postman : tests des API REST

### Objectif
Vérifier le fonctionnement de l'API de Juice Shop et, par la suite, tester sa sécurité (accès sans jeton, IDOR, injection SQL).

### Contenu
- `postman/juice-shop.postman_collection.json` : collection de requêtes avec tests automatiques
- `postman/juice-shop.postman_environment.json` : environnement (variable `baseUrl`)

### Requêtes réalisées
| Dossier | Requête | Rôle |
|---|---|---|
| (racine) | GET Liste des produits | Vérifie que l'API répond (code 200, temps, liste) |
| Auth | POST Créer compte | Crée un compte de test |
| Auth | POST Login | Récupère le jeton et l'enregistre dans l'environnement |

### Variables d'environnement
- `baseUrl` : adresse de l'application (`http://localhost:3000`)
- `token` : jeton d'authentification (rempli automatiquement par le script du login)
- `basketId` : identifiant du panier de l'utilisateur de test

### Captures d'écran
Voir `reports/screenshots/`.
