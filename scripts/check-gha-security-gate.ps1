param(
    [Parameter(Mandatory = $true)]
    [string]$CommitSha,

    [string]$Repository = "zineb-amghar/juice-shop-devops",
    [string]$CheckName = "Security Gate",
    [int]$TimeoutSeconds = 900,
    [int]$PollIntervalSeconds = 20,
    [string]$ApiBaseUrl = "https://api.github.com",
    [string]$OutputFile = "reports/gha-security-gate.json"
)

$ErrorActionPreference = "Stop"

$OutputDir = Split-Path -Parent $OutputFile
if ($OutputDir -and -not (Test-Path -LiteralPath $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
}

function Write-GateResult {
    param(
        [string]$GateStatus,
        [bool]$PromotionAllowed,
        [string]$CheckRunStatus,
        [string]$CheckRunConclusion,
        [string]$Reason,
        [string]$DetailsUrl
    )

    $result = [ordered]@{
        repository         = $Repository
        commitSha          = $CommitSha
        checkName          = $CheckName
        gateStatus         = $GateStatus
        promotionAllowed   = $PromotionAllowed
        checkRunStatus     = $CheckRunStatus
        checkRunConclusion = $CheckRunConclusion
        reason             = $Reason
        detailsUrl         = $DetailsUrl
        checkedAtUtc       = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
    }

    $result | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $OutputFile -Encoding UTF8
    Write-Host "================================"
    Write-Host "VERIFICATION SECURITY GATE GHA"
    Write-Host "================================"
    Write-Host "Commit SHA : $CommitSha"
    Write-Host "Statut     : $GateStatus"
    Write-Host "Check-run  : status=$CheckRunStatus conclusion=$CheckRunConclusion"
    Write-Host "Promotion  : $(if ($PromotionAllowed) { 'AUTORISEE' } else { 'BLOQUEE' })"
    Write-Host "Raison     : $Reason"
    Write-Host "================================"
}

$url = "$ApiBaseUrl/repos/$Repository/commits/$CommitSha/check-runs"
$headers = @{
    "Accept"     = "application/vnd.github+json"
    "User-Agent" = "Jenkins-DevSecOps"
}
# Optional read-only token passed exclusively via environment variable (never logged)
if ($env:GITHUB_TOKEN) {
    $headers["Authorization"] = "Bearer $($env:GITHUB_TOKEN)"
}

$deadline = (Get-Date).AddSeconds($TimeoutSeconds)

while ($true) {
    try {
        $response = Invoke-RestMethod -Uri $url -Headers $headers -TimeoutSec 20 -UseBasicParsing
    } catch {
        $statusCode = $null
        if ($_.Exception.Response -and $_.Exception.Response.StatusCode) {
            $statusCode = [int]$_.Exception.Response.StatusCode
        }
        $reason = if ($statusCode) {
            "API GitHub inaccessible (HTTP $statusCode)"
        } else {
            "API GitHub inaccessible ($($_.Exception.GetType().Name))"
        }
        Write-GateResult -GateStatus "UNAVAILABLE" -PromotionAllowed $false `
            -CheckRunStatus "unavailable" -CheckRunConclusion "unavailable" `
            -Reason $reason -DetailsUrl ""
        exit 2
    }

    $gateRuns = @($response.check_runs | Where-Object { $_.name -eq $CheckName })
    $latestRun = if ($gateRuns.Count -gt 0) {
        $gateRuns | Sort-Object -Property started_at -Descending | Select-Object -First 1
    } else {
        $null
    }

    if ($latestRun) {
        $runStatus = [string]$latestRun.status
        $runConclusion = [string]$latestRun.conclusion
        $detailsUrl = [string]$latestRun.html_url

        if ($runStatus -eq "completed") {
            if ($runConclusion -eq "success") {
                Write-GateResult -GateStatus "SUCCESS" -PromotionAllowed $true `
                    -CheckRunStatus $runStatus -CheckRunConclusion $runConclusion `
                    -Reason "Security Gate GitHub Actions reussi pour le meme commit" `
                    -DetailsUrl $detailsUrl
                exit 0
            }

            Write-GateResult -GateStatus "BLOCKED" -PromotionAllowed $false `
                -CheckRunStatus $runStatus -CheckRunConclusion $runConclusion `
                -Reason "Security Gate GitHub Actions non valide ($runConclusion)" `
                -DetailsUrl $detailsUrl
            exit 1
        }

        Write-Host "Security Gate en cours pour $CommitSha (status=$runStatus)..."
    } else {
        Write-Host "Aucun check-run '$CheckName' trouve pour $CommitSha pour le moment..."
    }

    if ((Get-Date) -ge $deadline) {
        $lastState = if ($latestRun) { [string]$latestRun.status } else { "missing" }
        Write-GateResult -GateStatus "BLOCKED" -PromotionAllowed $false `
            -CheckRunStatus $lastState -CheckRunConclusion "timeout" `
            -Reason "Timeout atteint sans resultat 'completed/success' du Security Gate" `
            -DetailsUrl $(if ($latestRun) { [string]$latestRun.html_url } else { "" })
        exit 1
    }

    Start-Sleep -Seconds $PollIntervalSeconds
}
