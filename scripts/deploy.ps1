param(
    [string]$ClusterName = "juice",
    [string]$Image = "localhost/juice-shop:devsecops-v4",
    [string]$Namespace = "juice-shop",
    [int]$LocalPort = 3202,
    [string]$ArchivePath = (Join-Path $HOME "devsecops-reports\v4\juice-shop-v4.tar"),
    [string]$ArchiveSha256File = (Join-Path $HOME "devsecops-reports\v4\juice-shop-v4.sha256.txt"),
    [switch]$AutoApprove
)

$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent $PSScriptRoot
$TerraformDir = Join-Path $RepoRoot "terraform-kind"
$TempArchive = Join-Path $env:TEMP "juice-shop-devsecops-v4.tar"
$CleanupTempArchive = $false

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
$env:CONTAINER_CONNECTION = "podman-k8s-root"

# 3. Check Podman
podman --connection podman-machine-default info | Out-Null
if ($LASTEXITCODE -ne 0) {
    throw "Podman is not available. Start the Podman machine."
}

# 4. Check local image
podman --connection podman-machine-default image exists $Image
if ($LASTEXITCODE -ne 0) {
    throw "Image not found locally: $Image"
}

# 5. Check Kind cluster
$Clusters = @(kind get clusters)
if ($LASTEXITCODE -ne 0 -or $Clusters -notcontains $ClusterName) {
    throw "Kind cluster '$ClusterName' does not exist."
}

# 6. Reuse existing validated archive if available, otherwise export
Write-Host "`nLoading image '$Image' into Kind cluster '$ClusterName'..."
$ArchiveToLoad = $null

if ($Image -eq "localhost/juice-shop:devsecops-v4" -and (Test-Path $ArchivePath)) {
    $UseExisting = $true
    if (Test-Path $ArchiveSha256File) {
        $ExpectedHash = (Get-Content $ArchiveSha256File -Raw).Trim().ToUpper()
        $ActualHash = (Get-FileHash -Path $ArchivePath -Algorithm SHA256).Hash.ToUpper()
        if ($ActualHash -ne $ExpectedHash) {
            Write-Warning "Existing archive SHA-256 mismatch. Re-exporting from Podman."
            $UseExisting = $false
        } else {
            Write-Host "Reusing validated archive (SHA-256 verified): $ArchivePath"
        }
    } else {
        Write-Warning "SHA-256 file missing. Re-exporting from Podman."
        $UseExisting = $false
    }

    if ($UseExisting) {
        $ArchiveToLoad = $ArchivePath
    }
}

if (-not $ArchiveToLoad) {
    Write-Host "Exporting image '$Image' to temporary archive..."
    podman --connection podman-machine-default save --format docker-archive -o $TempArchive $Image
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to export image."
    }
    $ArchiveToLoad = $TempArchive
    $CleanupTempArchive = $true
}

try {
    kind load image-archive $ArchiveToLoad --name $ClusterName
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to load image into Kind."
    }
}
finally {
    if ($CleanupTempArchive -and (Test-Path $TempArchive)) {
        Remove-Item $TempArchive -Force -ErrorAction SilentlyContinue
    }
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

# 8. Deploy via Terraform (do not combine with kubectl apply for the same resources)
Write-Host "`nInitializing Terraform in $TerraformDir..."
if (-not (Test-Path $TerraformDir)) {
    throw "Terraform directory not found: $TerraformDir"
}

Push-Location $TerraformDir
try {
    terraform init
    if ($LASTEXITCODE -ne 0) {
        throw "Terraform init failed."
    }

    Write-Host "`nGenerating Terraform plan..."
    terraform plan "-var=kube_context=kind-$ClusterName" "-var=namespace=$Namespace" "-var=image=$Image"
    if ($LASTEXITCODE -ne 0) {
        throw "Terraform plan failed."
    }

    if ($AutoApprove) {
        terraform apply -auto-approve "-var=kube_context=kind-$ClusterName" "-var=namespace=$Namespace" "-var=image=$Image"
    }
    else {
        terraform apply "-var=kube_context=kind-$ClusterName" "-var=namespace=$Namespace" "-var=image=$Image"
    }
    if ($LASTEXITCODE -ne 0) {
        throw "Terraform apply failed."
    }
}
finally {
    Pop-Location
}

# 9. Verify deployment
Write-Host "`nWaiting for Juice Shop deployment..."
kubectl rollout status deployment/juice-shop -n $Namespace --timeout=180s
if ($LASTEXITCODE -ne 0) {
    throw "Juice Shop deployment did not become ready."
}

Write-Host "`nPods:"
kubectl get pods -n $Namespace -o wide

Write-Host "`nService:"
kubectl get svc -n $Namespace

Write-Host "`n===================================="
Write-Host "       DEPLOYMENT SUCCESSFUL"
Write-Host "===================================="
Write-Host "NOTE: Port 8080 is reserved for Jenkins. Use localhost:$LocalPort for Kubernetes."
Write-Host "To access Juice Shop locally, run:"
Write-Host "kubectl port-forward --address 127.0.0.1 -n $Namespace svc/juice-shop ${LocalPort}:80"
Write-Host "Then open http://127.0.0.1:$LocalPort"
