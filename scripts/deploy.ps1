
param(
    [string]$ClusterName = "juice",
    [string]$Image = "localhost/juice-shop:devsecops-v2",
    [string]$Namespace = "juice-shop"
)

$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent $PSScriptRoot
$TerraformDir = Join-Path $RepoRoot "terraform-kind"
$Archive = Join-Path $env:TEMP "juice-shop-devsecops.tar"

Write-Host "===================================="
Write-Host "       JUICE SHOP DEPLOYMENT"
Write-Host "===================================="

# 1. Check required tools
foreach ($tool in @("podman", "kind", "kubectl", "terraform")) {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
        throw "Required tool not found: $tool"
    }
}

# 2. Configure Kind to use Podman
$env:KIND_EXPERIMENTAL_PROVIDER = "podman"

# 3. Check Podman
podman info | Out-Null
if ($LASTEXITCODE -ne 0) {
    throw "Podman is not available. Start the Podman machine."
}

# 4. Check local image
podman image exists $Image
if ($LASTEXITCODE -ne 0) {
    throw "Image not found locally: $Image"
}

# 5. Check Kind cluster
$Clusters = @(kind get clusters)
if ($LASTEXITCODE -ne 0 -or $Clusters -notcontains $ClusterName) {
    throw "Kind cluster '$ClusterName' does not exist."
}

# 6. Export and load image into Kind
Write-Host "`nLoading image into Kind..."

podman save -o $Archive $Image
if ($LASTEXITCODE -ne 0) {
    throw "Failed to export image."
}

kind load image-archive $Archive --name $ClusterName
if ($LASTEXITCODE -ne 0) {
    throw "Failed to load image into Kind."
}

# 7. Configure Kubernetes context
kubectl config use-context "kind-$ClusterName"
if ($LASTEXITCODE -ne 0) {
    throw "Failed to select Kubernetes context."
}

kubectl get nodes
if ($LASTEXITCODE -ne 0) {
    throw "Kubernetes cluster is not accessible."
}

# 8. Initialize Terraform
Write-Host "`nInitializing Terraform..."
if (-not (Test-Path $TerraformDir)) {
    throw "Terraform directory not found: $TerraformDir"
}
Push-Location $TerraformDir

try {
    terraform init
    if ($LASTEXITCODE -ne 0) {
        throw "Terraform init failed."
    }

    # 9. Plan
    terraform plan "-var=image=$Image"
    if ($LASTEXITCODE -ne 0) {
        throw "Terraform plan failed."
    }

    # 10. Apply
    terraform apply -auto-approve "-var=image=$Image"
    if ($LASTEXITCODE -ne 0) {
        throw "Terraform apply failed."
    }
}
finally {
    Pop-Location
}

# 11. Verify deployment
Write-Host "`nWaiting for Juice Shop deployment..."

kubectl rollout status deployment/juice-shop `
    -n $Namespace --timeout=180s

if ($LASTEXITCODE -ne 0) {
    throw "Juice Shop deployment did not become ready."
}

Write-Host "`nPods:"
kubectl get pods -n $Namespace

Write-Host "`nService:"
kubectl get svc -n $Namespace

Write-Host "`n===================================="
Write-Host "       DEPLOYMENT SUCCESSFUL"
Write-Host "===================================="
Write-Host "To access Juice Shop, run:"
Write-Host "kubectl port-forward -n $Namespace svc/juice-shop 8080:80"
Write-Host "Then open http://localhost:8080"
