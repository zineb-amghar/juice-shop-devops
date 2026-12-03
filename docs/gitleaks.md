# Gitleaks - Détection des secrets

## 1. Présentation

Gitleaks est un outil open source de sécurité permettant de détecter les informations sensibles exposées dans le code source et dans l'historique Git d'un projet.

Il permet notamment de rechercher :
- Les clés API (API Keys).
- Les mots de passe.
- Les jetons d'authentification (JWT).
- Les clés privées (Private Keys).

## 2. Objectif

Dans le cadre du projet OWASP Juice Shop DevSecOps, Gitleaks a été utilisé pour identifier les éventuels secrets présents dans le dépôt.

L'objectif est de réduire les risques d'exposition des informations sensibles et d'améliorer la sécurité du code source.


## 3. Environnement et installation

L'analyse a été réalisée dans l'environnement suivant :

- Système d'exploitation : Windows.
- Terminal utilisé : Windows PowerShell.
- Dépôt analysé : OWASP Juice Shop.
- Outil utilisé : Gitleaks version 8.30.1.

### Installation

Gitleaks a été installé à l'aide de Windows Package Manager (winget).

La version installée a été vérifiée à l'aide de la commande suivante :

```powershell
gitleaks version
```

Résultat obtenu :

```text
8.30.1
```



## 4. Réalisation des analyses avec Gitleaks

### 4.1 Analyse du code source actuel

Une première analyse a été effectuée sur les fichiers présents dans le répertoire actuel du projet OWASP Juice Shop.

La commande utilisée est :

```powershell
gitleaks dir . --redact --report-format json --report-path gitleaks-current-report.json
```

Cette commande permet de rechercher les informations sensibles dans les fichiers du projet.

L'option `--redact` permet de masquer les valeurs sensibles dans le rapport généré.

Le résultat de cette analyse est le suivant :

- Nombre total de détections : 75.
- Détections de type `generic-api-key` : 60.
- Détections de type `jwt` : 12.
- Détections de type `private-key` : 3.

Le rapport des résultats est généré au format JSON sous le nom `gitleaks-current-report.json`.


### 4.2 Analyse de l'historique Git

Une deuxième analyse a été réalisée afin de rechercher les informations sensibles dans l'historique des commits Git du projet.

La commande utilisée est :

```powershell
gitleaks git . --redact --report-format json --report-path gitleaks-report.json
```

Cette analyse permet de rechercher les éventuels secrets présents dans les différentes versions du code source enregistrées dans Git.

Le résultat obtenu indique :

- Nombre de détections signalées : 164.
- Nombre de commits parcourus : 14 205.

**Remarque :**

L'analyse a rencontré une erreur liée à un fichier DOCX dont le type n'est pas pris en charge par Gitleaks dans ce contexte. Par conséquent, l'analyse de l'historique Git n'a pas pu être considérée comme totalement complète.

Le rapport généré est enregistré au format JSON sous le nom `gitleaks-report.json`.

## 5. Analyse et interprétation des résultats

Après l'analyse des 75 détections obtenues lors du scan du code source actuel, une vérification du contexte des alertes a été réalisée afin de distinguer les secrets sensibles des données de test et des éventuels faux positifs.

### 5.1 Détections de type generic-api-key

Cette catégorie regroupe 60 détections.

L'analyse a permis d'identifier plusieurs types de données :

- Des identifiants et mots de passe utilisés dans les tests et les comptes de démonstration.
- Des secrets TOTP utilisés dans les tests d'authentification à deux facteurs.
- Des valeurs sensibles utilisées dans certains challenges de sécurité et tests Passkeys.
- Des identifiants de contrats Ethereum et des AAGUIDs pouvant être considérés comme des faux positifs.
- Certaines valeurs de test dont l'origine exacte n'a pas pu être confirmée.

Il est important de noter qu'un secret utilisé volontairement dans un test reste une donnée sensible et ne doit pas être considéré automatiquement comme inoffensif.

### 5.2 Détections de type JWT

Cette catégorie regroupe 12 détections réparties dans des fichiers de tests.

La vérification a montré que plusieurs valeurs sont utilisées comme fixtures JWT, notamment dans des tests portant sur les jetons forgés ou non signés.

Une valeur détectée dans un en-tête Authorization n'a pas pu être confirmée comme étant un JWT standard.

Ces résultats correspondent donc principalement à des données utilisées dans le contexte des tests. Ils ne constituent pas, à eux seuls, une preuve d'exposition de jetons d'authentification réels.

### 5.3 Détections de type private-key

Cette catégorie regroupe 3 détections réparties dans trois fichiers :

- `terraform/networking.tf`
- `infrastructure/terraform/networking.tf`
- `lib/insecurity.ts`

L'analyse a montré que les deux fichiers Terraform contiennent la même valeur de clé privée.

Dans `lib/insecurity.ts`, une clé privée est définie directement dans le code et utilisée notamment pour la signature JWT avec l'algorithme RS256 et pour une opération HMAC.

Cette situation doit être considérée comme sensible. Même si le projet utilise des éléments de démonstration ou des challenges pédagogiques, une clé privée codée en dur ne doit pas être considérée comme adaptée à un environnement de production.

### 5.4 Bilan de l'analyse

Les résultats montrent que les alertes de Gitleaks nécessitent une analyse contextuelle. Une détection automatique ne signifie pas nécessairement qu'il s'agit d'un secret réellement exposé, mais elle ne doit pas non plus être ignorée sans vérification.

Les valeurs sensibles identifiées dans le code et les tests doivent être examinées avec l'équipe avant toute modification ou suppression.


## 6. Captures d'écran

### 6.1 Vérification de l'installation

La version de Gitleaks installée sur le système :

![Vérification de la version de Gitleaks](../screenshots/gitleaks/01-gitleaks-version.png)

### 6.2 Analyse du code source actuel

Résultat de l'analyse des fichiers du projet :

![Analyse du code source actuel](../screenshots/gitleaks/02-gitleaks-current-scan.png)

### 6.3 Analyse de l'historique Git

Résultat de l'analyse de l'historique des commits :

![Analyse de l'historique Git](../screenshots/gitleaks/03-gitleaks-history-scan.png)


## 7. Conclusion

L'utilisation de Gitleaks dans le projet OWASP Juice Shop DevSecOps a permis d'effectuer une analyse des informations potentiellement sensibles présentes dans le code source et l'historique Git.

L'analyse du code source actuel a identifié 75 détections, réparties entre les catégories `generic-api-key` (60), `jwt` (12) et `private-key` (3).

Une vérification contextuelle a permis de distinguer les données de test, les secrets utilisés dans les challenges pédagogiques, les faux positifs probables et les éléments nécessitant une attention particulière. Certaines clés privées codées directement dans le code source ont notamment été identifiées comme des éléments sensibles à examiner avec l'équipe.

L'analyse de l'historique Git a signalé 164 détections sur 14 205 commits parcourus. Toutefois, cette analyse a rencontré des erreurs techniques, notamment liées à un fichier DOCX non pris en charge et à une erreur de lecture de fichiers à comparer. Les résultats de cette analyse ne peuvent donc pas être considérés comme exhaustifs.

Ce travail a permis de comprendre l'utilisation de Gitleaks, d'interpréter ses alertes et de souligner l'importance de vérifier régulièrement les secrets présents dans le code source et l'historique Git.

