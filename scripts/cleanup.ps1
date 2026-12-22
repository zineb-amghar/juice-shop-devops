param(
    [string]$ClusterName = "juice",
    [string]$Namespace = "juice-shop",
    [string]$Image = "localhost/juice-shop:devsecops-v2",
    [switch]$AutoApprove
)

$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent $PSScriptRoot
$TerraformDir = Join-Path $RepoRoot "terraform-kind"

Write-Host "===================================="
Write-Host "        JUICE SHOP CLEANUP"
Write-Host "===================================="
Write-Host "Scope: Kubernetes resources managed by Terraform in namespace '$Namespace' only."
Write-Host "Preserved: Kind cluster '$ClusterName', Podman machine, Jenkins container and volumes."

if (-not (Get-Command terraform -ErrorAction SilentlyContinue)) {
    throw "Required tool not found: terraform"
}

if (-not (Test-Path $TerraformDir)) {
    throw "Terraform directory not found: $TerraformDir"
}

Push-Location $TerraformDir
try {
    if ($AutoApprove) {
        terraform destroy -auto-approve "-var=kube_context=kind-$ClusterName" "-var=namespace=$Namespace" "-var=image=$Image"
    }
    else {
        terraform destroy "-var=kube_context=kind-$ClusterName" "-var=namespace=$Namespace" "-var=image=$Image"
    }

    if ($LASTEXITCODE -ne 0) {
        throw "Terraform destroy failed."
    }
}
finally {
    Pop-Location
}

Write-Host "`nCleanup completed successfully."
Write-Host "The Kubernetes resources managed by Terraform were removed."
Write-Host "The Kind cluster, Podman machine, and Jenkins resources were NOT deleted."
