# Démo du membre 2 • Zineb
## Déploiement local de Juice Shop V4 avec Podman, Kind, Kubernetes et Terraform

**Durée visée — 4 min 30, avec 30 secondes de marge.** Le déploiement local a déjà été effectué manuellement. Pendant la soutenance, on vérifie la version exécutée, la conformité de l’infrastructure et la réponse de l’application.

**Mémo pour Zineb** — Ma khassekch t7efdi les commandes. Copie chaque ligne séparément. 9bel ma ybda lprof, wajdi les étapes 3 à 5 et 13. Khalli la fenêtre B ma7loula. 9ddam lprof, diri 1 et 2, puis 6 à 12, et sali b les deux liens.

| Temps | Chno twerri |
|---|---|
| 0:00 – 0:40 | L’image V4 et le conteneur de test dans Podman |
| 0:40 – 1:20 | Le cluster Kind et son nœud |
| 1:20 – 2:15 | Le déploiement, le pod, le service et la version V4 |
| 2:15 – 3:30 | Les fichiers Terraform et les trois vérifications |
| 3:30 – 4:30 | La boutique, l’API et le passage à Fatima Ezahra |

## Avant la soutenance

Ouvre deux fenêtres PowerShell. La fenêtre **A** sert aux vérifications. La fenêtre **B** garde la connexion avec Kubernetes ouverte. Utilise une fenêtre A dédiée à cette démo, car les étapes 3 à 5 modifient ses variables d’environnement.

Dans **A**, place-toi à la racine du projet.

```powershell
Set-Location "$HOME\juice-shop-devops"
```

```powershell
podman machine list
```

Vérifie que `podman-machine-default` et `podman-k8s` sont en marche. Si une machine est arrêtée, exécute uniquement la ligne qui la concerne.

```powershell
podman machine start podman-machine-default
podman machine start podman-k8s
```

Prépare les étapes **3 à 5** dans A. Vérifie le cluster avec **6 à 9**, puis suis **13** pour tester l’accès. Ouvre les deux pages du navigateur à l’avance. Garde Jenkins sur `8080`.

## 1 et 2 • Montrer l’image et le conteneur Podman

### 1. Retrouver l’image V4

```powershell
podman --connection podman-machine-default images localhost/juice-shop:devsecops-v4
```

Montre la colonne **TAG** avec `devsecops-v4`. La dernière vérification indiquait une taille de 365 MB. Elle peut changer après une reconstruction.

### 2. Vérifier le conteneur de test

```powershell
podman --connection podman-machine-default ps --filter name=juice-shop-v4-test
```

Montre `juice-shop-v4-test`, son état `Up` et `127.0.0.1:3204->3000/tcp`. Si la liste est vide, ce conteneur de test ne tourne pas. Vérifie Kubernetes séparément à l’étape 9.

**Chno tgouli**

> Voici l’image V4 que nous avons construite. Une image sert de modèle pour lancer un conteneur. Ici, nous avons une instance de test sur le port 3204. Je vais maintenant vérifier quelle version tourne dans Kubernetes.

## 3 à 7 • Accéder au cluster Kind

### 3. Rendre les outils accessibles dans PowerShell A

```powershell
$env:Path = "$HOME\tools;$env:Path"
```

### 4. Indiquer à Kind qu’il utilise Podman

```powershell
$env:KIND_EXPERIMENTAL_PROVIDER = "podman"
```

### 5. Choisir la connexion Podman qui héberge le cluster

```powershell
$env:CONTAINER_CONNECTION = "podman-k8s-root"
```

Ces trois commandes peuvent ne rien afficher. Si tu ouvres une nouvelle fenêtre A, refais-les. Les étapes 1 et 2 précisent leur propre connexion.

### 6. Afficher le cluster

```powershell
kind get clusters
```

Montre la ligne `juice`. Le nom du cluster est `juice` et le contexte utilisé par kubectl est `kind-juice`.

### 7. Vérifier le nœud

```powershell
kubectl --context kind-juice get nodes
```

Montre `juice-control-plane` et la colonne **STATUS** qui doit indiquer `Ready`.

**Chno tgouli**

> Kind nous permet de faire fonctionner un cluster Kubernetes local avec Podman. Notre cluster s’appelle juice. Son unique nœud est Ready. Nous allons maintenant vérifier l’application qui tourne dessus.

## 8 et 9 • Prouver que Kubernetes exécute la V4

### 8. Afficher les ressources de Juice Shop

```powershell
kubectl --context kind-juice -n juice-shop get deployment,pods,svc
```

| Ligne à montrer | Résultat attendu | Ce que tu expliques |
|---|---|---|
| `deployment.apps/juice-shop` | `1/1` disponible | Le Deployment maintient le nombre de copies demandé. |
| `pod/juice-shop-…` | `1/1 Running` | Le pod héberge le conteneur de l’application. Son nom peut changer. |
| `service/juice-shop` | `ClusterIP` et `80/TCP` | Le Service donne un point d’accès interne stable au pod. |

### 9. Lire le nom de l’image dans le pod

```powershell
kubectl --context kind-juice -n juice-shop get pods -o custom-columns="POD:.metadata.name,IMAGE:.spec.containers[0].image,STATUS:.status.phase"
```

**La ligne à montrer au professeur** contient `localhost/juice-shop:devsecops-v4` et `Running`.

**Chno tgouli**

> Nous avons migré de la V2 à la V4. La colonne IMAGE montre que le pod utilise le tag devsecops-v4. La colonne READY indique que le conteneur est prêt. Le Service donne accès à l’application à l’intérieur du cluster.

## 10 à 12 • Vérifier l’infrastructure avec Terraform

Ouvre brièvement `terraform-kind/main.tf` dans VS Code. Montre les ressources Namespace, Deployment et Service. Le namespace regroupe les ressources de Juice Shop. Garde `variables.tf` à côté si le professeur demande où sont définis les paramètres.

### 10. Valider la configuration

```powershell
terraform -chdir=terraform-kind validate
```

Résultat attendu — `Success! The configuration is valid.` Cette vérification porte sur la configuration Terraform.

### 11. Montrer les ressources suivies par Terraform

```powershell
terraform -chdir=terraform-kind state list
```

```text
kubernetes_deployment.juice
kubernetes_namespace.juice
kubernetes_service.juice
```

### 12. Comparer la configuration à l’infrastructure

```powershell
terraform -chdir=terraform-kind plan
```

Attends la fin du calcul. Lors de la validation précédente, Terraform a affiché le message suivant.

```text
No changes. Your infrastructure matches the configuration.
```

**Chno tgouli si ce message apparaît**

> Nous décrivons notre infrastructure dans des fichiers Terraform. La configuration est valide et Terraform suit trois ressources. Le plan vient de comparer leur état à la configuration attendue. Il ne propose aucune modification.

Si le plan propose un changement, montre la différence et précise qu’elle reste à examiner. Ne lance ni `apply` ni `destroy` pendant la démonstration.

## 13 • Ouvrir la boutique et l’API Kubernetes

**À préparer avant la démo.** Le port `8080` est déjà utilisé par Jenkins. On utilise `3202` pour garder la même adresse que Postman et Newman.

Dans **A**, commence par vérifier si la connexion fonctionne déjà.

```powershell
(Invoke-WebRequest -Uri "http://127.0.0.1:3202/api/Products" -UseBasicParsing -TimeoutSec 10).StatusCode
```

- Si tu obtiens **200** et que la redirection Kubernetes est déjà ouverte, garde-la et passe aux deux liens.
- Si le test échoue, lance la commande suivante dans **B**. Si le port est occupé, consulte le dépannage.

```powershell
& "$HOME\tools\kubectl.exe" --context kind-juice -n juice-shop port-forward --address 127.0.0.1 svc/juice-shop 3202:80
```

```text
Forwarding from 127.0.0.1:3202 -> 3000
```

**Khalli B ma7loula.** C’est normal si PowerShell ne rend pas la main. Le port local 3202 redirige vers le port 80 du Service, qui cible le port 3000 du pod. Refais le test HTTP dans A et vérifie que tu obtiens **200**.

### Les deux onglets à montrer au professeur

1. [Juice Shop V4 sur Kubernetes](http://127.0.0.1:3202/) — Actualise la boutique. Montre le nom et le prix d’un produit visible.
2. [API des produits](http://127.0.0.1:3202/api/Products) — Montre `status` avec la valeur `success` et la liste `data`. Utilise **Ctrl + F** pour retrouver le même produit et montre ses champs `name` et `price`.

**Chno tgouli**

> Nous accédons au Service Kubernetes depuis ce PC grâce à une redirection locale. Voici le catalogue affiché dans la boutique. Dans le deuxième onglet, l’API renvoie les produits au format JSON. On retrouve le même nom et le même prix. Nous avons donc vérifié la version du pod, la configuration de l’infrastructure et la réponse de l’application.

**Passage à Fatima Ezahra**

> Fatima Ezahra va maintenant utiliser cette même adresse pour vérifier automatiquement le comportement de l’API avec Postman et Newman.

Garde la fenêtre B ouverte pendant les tests de Fatima. Arrête la redirection avec **Ctrl + C** seulement quand l’équipe a terminé.

## Dépannage rapide

### Le port 3202 est occupé ou Chrome affiche ERR_CONNECTION_RESET

Dans A, copie cette commande en une seule ligne.

```powershell
Get-NetTCPConnection -LocalPort 3202 -State Listen -ErrorAction SilentlyContinue | ForEach-Object { Get-CimInstance Win32_Process -Filter "ProcessId = $($_.OwningProcess)" } | Format-List ProcessId,Name,CommandLine
```

1. Si aucune ligne ne s’affiche, relance la redirection de l’étape 13 dans B.
2. Si la ligne confirme `kubectl` avec `port-forward`, `svc/juice-shop` et `3202:80`, et que le test HTTP échoue, retrouve la fenêtre de cette redirection. Fais **Ctrl + C** dans cette fenêtre uniquement, puis relance l’étape 13.
3. Si un autre processus occupe le port, laisse-le tourner. Pour vérifier la boutique, utilise temporairement `3212:80` dans la commande de B, puis remplace `3202` par `3212` dans les deux liens et dans `baseUrl` de Postman si nécessaire.
4. Si la connexion échoue encore, refais les étapes 7 à 9 et lis l’erreur affichée dans B. Un pod `Running` ne suffit pas à confirmer que la redirection fonctionne.

### Kind ne trouve pas le cluster

Refais les étapes 3 à 5 dans A, puis vérifie le conteneur du nœud.

```powershell
podman --connection podman-k8s-root ps -a
```

Uniquement si `juice-control-plane` existe et affiche `Exited`, redémarre-le.

```powershell
podman --connection podman-k8s-root start juice-control-plane
```

Attends que l’étape 7 affiche `Ready` avant de continuer.

### PowerShell affiche >> après un collage

Dans la fenêtre A, fais **Ctrl + C** pour annuler la saisie incomplète. Copie une commande à la fois, sans le texte `PS C:\…>` ni le numéro de l’étape.

### Solution de secours

Si Kubernetes reste inaccessible et que l’étape 2 affiche `Up`, ouvre [l’instance de test Podman](http://127.0.0.1:3204/). Précise au professeur qu’il s’agit du conteneur de test indépendant. Cette page ne prouve pas que l’accès Kubernetes fonctionne.

