# Monitoring Kubernetes (Prometheus / Grafana)

## Contexte
Configuration de supervision de l'application **OWASP Juice Shop** déployée dans Kubernetes (namespace `juice-shop`, service `juice-shop:80`).

## Fichiers
- `monitoring/prometheus-k8s.yml` : configuration de scraping Prometheus pointant vers `juice-shop.juice-shop.svc.cluster.local:80/metrics`.
- `monitoring/grafana-dashboard-k8s.json` : tableau de bord Grafana adapté aux métriques réellement exposées par Juice Shop.
- `monitoring/grafana-dashboard.json` : tableau de bord complet officiel Juice Shop (existant).

## Métriques vérifiées sur `/metrics`
Vérification effectuée sur `http://127.0.0.1:3201/metrics` (`localhost/juice-shop:devsecops-v2`, HTTP 200) :
- `up{job="juice-shop-k8s"}` : état de disponibilité de la cible (métrique interne Prometheus).
- `process_resident_memory_bytes{app="juiceshop"}` : mémoire résidente du processus Node.js.
- `http_requests_count{status_code="...",app="juiceshop"}` : compteur de requêtes HTTP par classe de statut (`2XX`, `3XX`, `4XX`). *(Adapté : l'expression initiale utilisait `http_requests_total`, qui n'est pas exposée par cette version de Juice Shop.)*

## Provenance
Configuration initiale proposée par Loubna (`origin/loubna_douma`, commit `999b2717c`), adaptée au service réel `juice-shop.juice-shop.svc.cluster.local:80` et aux métriques réelles.
