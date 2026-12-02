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

Les résultats obtenus lors de l'analyse du projet sont répartis en trois catégories principales :

### 5.1 Détections de type generic-api-key

Cette catégorie contient 60 détections.

Elles correspondent à des chaînes de caractères identifiées comme pouvant représenter des clés API ou d'autres informations sensibles.

Une vérification du contexte de chaque détection est nécessaire afin de distinguer les véritables secrets des données de test et des valeurs utilisées dans le projet.

### 5.2 Détections de type JWT

Cette catégorie contient 12 détections.

Ces détections concernent des chaînes identifiées comme pouvant être des jetons JSON Web Token (JWT).

Plusieurs détections apparaissent dans des fichiers de tests. Leur nature doit être vérifiée avant de les considérer comme des jetons réellement exposés.

### 5.3 Détections de type private-key

Cette catégorie contient 3 détections.

Elles concernent des clés privées détectées dans les fichiers du projet, notamment dans les fichiers Terraform et dans `lib/insecurity.ts`.

Ces détections nécessitent une attention particulière, car l'exposition d'une véritable clé privée peut représenter un risque de sécurité.

Les valeurs sensibles ne sont pas reproduites dans cette documentation.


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

L'utilisation de Gitleaks dans le projet OWASP Juice Shop DevSecOps a permis d'identifier plusieurs éléments susceptibles de contenir des informations sensibles.

L'analyse du code source actuel a révélé 75 détections, tandis que l'analyse de l'historique Git a signalé 164 détections. Cette deuxième analyse a toutefois rencontré une erreur liée à un fichier DOCX.

Les résultats obtenus montrent l'importance de vérifier régulièrement le code source et l'historique Git afin de limiter les risques d'exposition des informations sensibles.

Ce travail a également permis de se familiariser avec l'utilisation de Gitleaks et l'analyse des alertes de sécurité.

