# Monitoring & Scanners (Grype / Dockle)

## Image ciblee
- localhost/juice-shop:devsecops-v2

## Scripts PowerShell (non testes localement)
> Note : En raison d'un manque d'espace disque local sur Windows (C:), les outils Grype et Dockle n'ont pas pu etre executes localement. Les scripts ci-dessous sont prets mais non testes et destines a etre valides/integres dans Jenkins.

### Executer Grype
```powershell
.\scripts\run-grype.ps1 -Image "localhost/juice-shop:devsecops-v2" -OutDir "reports"