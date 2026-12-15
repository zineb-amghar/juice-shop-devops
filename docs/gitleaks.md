# Gitleaks - Détection des secrets

## 1. Présentation

Gitleaks est un outil open source de sécurité permettant de détecter les informations sensibles exposées dans le code source et dans l'historique Git d'un projet.

Il permet notamment de rechercher :
- Les clés API (API Keys).
- Les mots de passe.
- Les jetons d'authentification (JWT).
- Les clés privées (Private Keys).
- D'autres chaînes de caractères pouvant représenter des secrets.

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

Une deuxième analyse a été réalisée afin de rechercher les informations sensibles dans l'ensemble de l'historique des commits Git du projet.

Lors de la première tentative, l'analyse a rencontré une erreur liée au traitement d'un fichier DOCX. Après investigation, le problème a été identifié au niveau d'une configuration système de Git utilisant un mécanisme de conversion de fichiers (`textconv`).

Pour contourner temporairement ce problème, la configuration système de Git a été désactivée pour la session PowerShell en cours à l'aide de la commande :

```powershell
$env:GIT_CONFIG_NOSYSTEM = "1"
```

L'analyse a ensuite été relancée avec la commande suivante :

```powershell
gitleaks git . --redact --report-format json --report-path gitleaks-history-fixed-report.json
```

Cette fois, l'analyse s'est terminée sans erreur.

Les résultats obtenus sont les suivants :

- Nombre total de détections : 223.
- Détections de type `generic-api-key` : 164.
- Détections de type `jwt` : 53.
- Détections de type `private-key` : 6.
- Nombre de commits parcourus : 21 298.
- Volume analysé : environ 67,88 MB.
- Durée de l'analyse : environ 18,8 secondes.

Le rapport des résultats est enregistré au format JSON sous le nom `gitleaks-history-fixed-report.json`.

**Remarque :** Les 223 détections correspondent aux alertes signalées automatiquement par Gitleaks dans l'historique Git. Elles ne représentent pas nécessairement 223 secrets réels ou distincts. Une analyse contextuelle a été réalisée sur les détections afin d'identifier leur nature et leur utilisation. Cependant, toutes les valeurs n'ont pas pu être confirmées comme valides ou invalides en dehors de leur contexte d'origine.

## 5. Analyse et interprétation des résultats

Après les analyses du code source actuel et de l'historique Git, une vérification contextuelle des alertes a été réalisée.

Cette étape permet de distinguer les données utilisées dans les tests, les secrets présents dans le code de l'application, les identifiants publics et les éventuels faux positifs.

### 5.1 Détections de type `generic-api-key`

Le scan du code source actuel a identifié 60 détections de type `generic-api-key`, tandis que l'analyse de l'historique Git en a signalé 164.

La vérification contextuelle de plusieurs fichiers a permis d'identifier notamment :

- Des identifiants et mots de passe utilisés dans les tests API et les tests automatisés.
- Des secrets TOTP utilisés dans les tests d'authentification à deux facteurs.
- Des données d'authentification présentes dans des fichiers de données statiques.
- Des valeurs utilisées dans les tests Web3 et Passkeys.
- Des identifiants publics de contrats Ethereum et des AAGUIDs pouvant être considérés comme des faux positifs.

Certaines valeurs sont clairement associées à des tests ou à des challenges pédagogiques. Toutefois, leur présence dans un contexte de test ne suffit pas à prouver qu'elles sont inoffensives ou invalides en dehors de ce contexte.

Les identifiants présents dans les fichiers de données statiques et les secrets utilisés pour les mécanismes d'authentification nécessitent une attention particulière.

### 5.2 Détections de type `JWT`

Le scan actuel a signalé 12 détections de type `jwt`, contre 53 dans l'historique Git.

La vérification contextuelle a montré que plusieurs valeurs sont utilisées comme fixtures JWT dans des tests, notamment pour tester les jetons expirés, forgés ou non signés.

Certaines valeurs sont utilisées dans des en-têtes `Authorization` ou dans des scénarios de test liés à l'authentification.

Ces résultats correspondent principalement à des données présentes dans le contexte des tests. Néanmoins, leur validité et leur utilisation éventuelle en dehors de ces tests n'ont pas été systématiquement confirmées.

### 5.3 Détections de type `private-key`

Le scan du code source actuel a identifié 3 détections réparties dans les fichiers suivants :

- `terraform/networking.tf`
- `infrastructure/terraform/networking.tf`
- `lib/insecurity.ts`

L'analyse a montré que les deux fichiers Terraform contiennent la même valeur de clé privée.

Dans `lib/insecurity.ts`, une clé privée est définie directement dans le code et utilisée notamment pour la signature JWT avec l'algorithme RS256 et pour une opération HMAC.

L'analyse de l'historique Git a également signalé 6 détections de type `private-key`. Elles concernent notamment des fichiers Terraform, un ancien fichier `lib/insecurity.js` et un fichier de test Passkeys.

Ces résultats montrent que des clés privées ont été présentes dans différentes versions du dépôt. Même lorsqu'elles sont utilisées dans un contexte de démonstration ou de test, les clés privées codées en dur doivent être examinées et ne doivent pas être considérées comme adaptées à un environnement de production.

### 5.4 Bilan de l'analyse

Les résultats montrent que les alertes générées automatiquement par Gitleaks nécessitent une analyse contextuelle.

Une détection ne signifie pas nécessairement qu'il s'agit d'un secret réellement exploitable. Cependant, elle ne doit pas non plus être ignorée sans vérification.

La revue a permis d'identifier plusieurs catégories de données :

- Des identifiants utilisés dans les tests et les comptes de démonstration.
- Des secrets d'authentification, notamment des valeurs TOTP et JWT.
- Des clés privées présentes dans le code ou dans l'historique Git.
- Des identifiants publics pouvant provoquer des faux positifs.

La validité de certaines valeurs et leur éventuelle utilisation en dehors des tests n'ont pas pu être confirmées. Les éléments sensibles identifiés doivent donc être examinés avec l'équipe avant toute modification ou suppression.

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

L'utilisation de Gitleaks dans le projet OWASP Juice Shop DevSecOps a permis d'effectuer une analyse des informations potentiellement sensibles présentes dans le code source actuel et dans l'historique Git.

L'analyse du code source actuel a identifié 75 détections, réparties entre les catégories `generic-api-key` (60), `jwt` (12) et `private-key` (3).

L'analyse de l'historique Git, qui s'est terminée sans erreur après la résolution du problème lié à la configuration système de Git, a signalé 223 détections sur 21 298 commits parcourus. Ces alertes sont réparties entre `generic-api-key` (164), `jwt` (53) et `private-key` (6).

La vérification contextuelle a permis de mieux comprendre la nature de plusieurs alertes et de distinguer les données de test, les secrets d'authentification, les clés privées et les faux positifs probables.

Ce travail a permis de comprendre l'utilisation de Gitleaks, d'interpréter ses résultats et de souligner l'importance de contrôler régulièrement les secrets présents aussi bien dans le code source que dans l'historique Git.
