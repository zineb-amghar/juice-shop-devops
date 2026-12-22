# Grafana : visualisation des métriques de Juice Shop

## Rôle
Grafana transforme les métriques collectées par Prometheus en graphiques
pour surveiller l'application en temps réel.

## Mise en place
```powershell
podman run -d --name grafana --network monitoring -p 3001:3000 docker.io/grafana/grafana
```
- Interface : http://localhost:3001
- Source de données : Prometheus, URL `http://prometheus:9090`
- Dashboard importé depuis `monitoring/grafana-dashboard.json`

## Vérification
En générant du trafic sur http://localhost:3000, les panneaux se mettent
à jour (voir captures).

## Captures
![Dashboard Grafana](captures/grafana-dashboard.png)
![Dashboard Grafana 2](captures/grafana-dashboard1.png)