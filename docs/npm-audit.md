# npm audit – Analyse des vulnérabilités des dépendances

## 1. Présentation

**npm audit** est un outil intégré à npm permettant d'analyser les dépendances d'un projet Node.js afin d'identifier les vulnérabilités de sécurité connues.

Il compare les versions des packages installés avec les informations de sécurité disponibles dans la base de données npm.

L'objectif est de détecter les dépendances vulnérables, d'évaluer leur niveau de gravité et d'identifier les mises à jour correctives éventuellement disponibles.

## 2. Environnement d'analyse

| Élément | Version / Information |
|---|---|
| Projet | OWASP Juice Shop |
| Version du projet | 20.4.0-SNAPSHOT |
| Node.js | v22.20.0 |
| npm | 10.9.3 |
| Fichier analysé | package-lock.json |
| Outil | npm audit |

## 3. Méthodologie

L'analyse a été réalisée à l'aide de la commande suivante :

```powershell
npm.cmd audit --json > npm-audit-final.json
```

L'option `--json` permet de générer un rapport structuré au format JSON.

Le rapport obtenu a ensuite été exploité afin de :
- Identifier les dépendances présentant des vulnérabilités.
- Classer les vulnérabilités selon leur niveau de gravité.
- Distinguer les dépendances directes et transitives.
- Identifier les correctifs proposés par npm.

## 4. Résultats globaux

L'analyse a identifié **37 entrées de dépendances vulnérables** parmi 1248 dépendances.

### Répartition selon le niveau de gravité

| Niveau | Nombre |
|---|---:|
| Critical | 6 |
| High | 11 |
| Moderate | 18 |
| Low | 2 |
| Info | 0 |
| **Total** | **37** |

### Visualisation

```text
Critical  :  6  ██████
High      : 11  ███████████
Moderate  : 18  ██████████████████
Low       :  2  ██
```

Les vulnérabilités Critical et High nécessitent une attention prioritaire en raison de leur niveau de gravité.

## 5. Dépendances directes et transitives

Les résultats permettent de distinguer deux catégories :

| Type de dépendance | Nombre |
|---|---:|
| Directes | 14 |
| Transitives | 23 |
| **Total** | **37** |

- **Dépendance directe :** package déclaré directement dans le projet.
- **Dépendance transitive :** package introduit indirectement par une autre dépendance.

Cette distinction permet de mieux identifier l'origine des vulnérabilités et les dépendances susceptibles de nécessiter une mise à jour.

## 6. Vulnérabilités critiques et élevées

### 6.1. Vulnérabilités critiques

| Package | Type |
|---|---|
| crypto-js | Transitive |
| jsonwebtoken | Directe |
| lodash | Transitive |
| marsdb | Directe |
| pdfkit | Directe |
| tar | Transitive |

### 6.2. Vulnérabilités élevées

| Package | Type |
|---|---|
| @cyclonedx/cyclonedx-npm | Directe |
| cacache | Transitive |
| ethers | Directe |
| express-jwt | Directe |
| jws | Transitive |
| make-fetch-happen | Transitive |
| moment | Transitive |
| node-gyp | Transitive |
| sanitize-html | Directe |
| sqlite3 | Directe |
| ws | Transitive |

Ces résultats identifient les packages prioritaires pour une analyse complémentaire et une éventuelle mise à jour.

La présence d'une vulnérabilité dans une dépendance ne prouve pas, à elle seule, que celle-ci est exploitable dans le contexte de l'application.

## 7. Disponibilité des correctifs

L'analyse des propriétés `fixAvailable` du rapport indique :

| État | Nombre |
|---|---:|
| Correctif disponible | 34 |
| Aucun correctif disponible | 3 |
| **Total** | **37** |

Un correctif disponible signifie que npm propose une solution de mise à jour. Cette solution doit toutefois être examinée avant son application, notamment lorsque celle-ci implique une mise à jour majeure pouvant introduire des incompatibilités.

## 8. Analyse et interprétation

Les résultats montrent que le projet possède plusieurs dépendances présentant des vulnérabilités connues.

Les principaux constats sont :

- Présence de 6 entrées classées Critical.
- Présence de 11 entrées classées High.
- Présence de vulnérabilités dans des dépendances directes et transitives.
- Disponibilité de correctifs proposés pour 34 entrées.
- Absence de correctif proposé pour 3 entrées.

Ces résultats nécessitent une attention particulière concernant les dépendances utilisées dans les fonctionnalités sensibles de l'application, notamment l'authentification, la gestion des données et le traitement des fichiers.

Il est important de préciser que npm audit réalise une analyse des dépendances à partir des vulnérabilités connues. Il ne démontre pas directement l'exploitabilité de chaque vulnérabilité dans l'application.

## 9. Conclusion

L'utilisation de npm audit a permis d'identifier 37 entrées de dépendances vulnérables dans le projet OWASP Juice Shop.

Cette analyse a mis en évidence différents niveaux de gravité, avec 6 entrées critiques et 11 entrées élevées.

Les résultats constituent une base pour prioriser les actions de sécurisation et planifier les mises à jour des dépendances.

**Remarque :** cette étape correspond à une analyse de sécurité (Software Composition Analysis – SCA). Aucune correction automatique des dépendances n'a été appliquée pendant cette analyse.

## 10. Rapport généré

Le rapport JSON détaillé est disponible dans le fichier :

`npm-audit-final.json`

Il contient les informations détaillées sur les dépendances vulnérables, leur gravité, les avis de sécurité associés et les correctifs proposés par npm.