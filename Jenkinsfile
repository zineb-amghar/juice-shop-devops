pipeline {
    agent any

    options {
        skipDefaultCheckout(true)
        timeout(time: 90, unit: 'MINUTES')
    }

    parameters {
        booleanParam(
            name: 'TEST_FAILURE',
            defaultValue: false,
            description: 'Tester une notification Discord en cas d echec'
        )
    }

    stages {

        stage('Test notification Discord') {
            steps {
                script {
                    if (params.TEST_FAILURE) {
                        error('Echec volontaire pour tester Discord')
                    }
                }
            }
        }

        stage('Verification du code source') {
            steps {
                timeout(time: 5, unit: 'MINUTES') {
                    retry(3) {
                        checkout scm
                    }
                }
                echo 'Connexion Jenkins-GitHub reussie'
                sh 'git rev-parse HEAD'
                sh 'test -f package.json && test -f Dockerfile.devsecops && test -f scripts/check-gha-security-gate.ps1'
                script {
                    env.SOURCE_REVISION = sh(script: 'git rev-parse HEAD', returnStdout: true).trim()
                    env.JUICE_IMAGE = "localhost/juice-shop:ci-${env.BUILD_NUMBER}-${env.SOURCE_REVISION.take(12)}"
                    env.SECURITY_GATE_STATUS = 'UNCHECKED'
                    env.PROMOTION_ALLOWED = 'false'
                }
                sh 'git archive --format=tar.gz -o devsecops-source.tar.gz HEAD'
                stash name: 'build-source', includes: 'devsecops-source.tar.gz'
                sh 'rm -f devsecops-source.tar.gz'
                stash name: 'gha-gate-script', includes: 'scripts/check-gha-security-gate.ps1'
                stash name: 'newman-inputs', includes: 'tests-appsec/postman/juice-shop-newman-safe.postman_collection.json,tests-appsec/postman/Juice Shop Local.postman_environment.json'
                echo 'Fichiers Postman et script Security Gate sauvegardes'
            }
        }

        stage('Verification Security Gate GitHub Actions') {
            agent { label 'windows-podman' }
            options {
                timeout(time: 20, unit: 'MINUTES')
                skipDefaultCheckout()
            }
            steps {
                deleteDir()
                unstash 'gha-gate-script'
                script {
                    def gateExit = powershell(
                        returnStatus: true,
                        script: '''
                            $ErrorActionPreference = "Stop"
                            & powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass `
                                -File "./scripts/check-gha-security-gate.ps1" `
                                -CommitSha $env:SOURCE_REVISION `
                                -TimeoutSeconds 900 `
                                -PollIntervalSeconds 20 `
                                -OutputFile "reports/gha-security-gate.json"
                            exit $LASTEXITCODE
                        '''
                    )

                    if (fileExists('reports/gha-security-gate.json')) {
                        def gateSummary = powershell(
                            returnStdout: true,
                            script: '''
                                $d = Get-Content -LiteralPath "reports/gha-security-gate.json" -Raw | ConvertFrom-Json
                                Write-Output "$($d.gateStatus)|$($d.promotionAllowed.ToString().ToLower())"
                            '''
                        ).trim()
                        def parts = gateSummary.split('\\|')
                        env.SECURITY_GATE_STATUS = (parts.size() > 0 && parts[0]) ? parts[0] : 'UNAVAILABLE'
                        env.PROMOTION_ALLOWED = (parts.size() > 1 && parts[1] == 'true') ? 'true' : 'false'
                        archiveArtifacts artifacts: 'reports/gha-security-gate.json', fingerprint: true
                    } else if (gateExit == 0) {
                        // Never assume success without a verified report file
                        env.SECURITY_GATE_STATUS = 'UNAVAILABLE'
                        env.PROMOTION_ALLOWED = 'false'
                    } else {
                        env.SECURITY_GATE_STATUS = (gateExit == 2) ? 'UNAVAILABLE' : 'BLOCKED'
                        env.PROMOTION_ALLOWED = 'false'
                    }

                    echo "Resultat Security Gate GHA : ${env.SECURITY_GATE_STATUS} (promotion autorisee : ${env.PROMOTION_ALLOWED})"
                    if (env.SECURITY_GATE_STATUS != 'SUCCESS') {
                        echo 'Les analyses locales isolees vont s executer, mais la promotion/deploiement automatique sera bloquee.'
                    }
                }
            }
        }

        stage('Initialisation DevSecOps') {
            steps {
                echo 'Pipeline DevSecOps initialisee'
            }
        }

        stage('Construction image personnalisee') {
            agent { label 'windows-podman' }
            options {
                timeout(time: 45, unit: 'MINUTES')
                skipDefaultCheckout()
            }
            steps {
                deleteDir()
                unstash 'build-source'
                powershell '''
                    $ErrorActionPreference = "Stop"
                    New-Item -ItemType Directory -Path source -Force | Out-Null
                    tar.exe -xzf devsecops-source.tar.gz -C source
                    if ($LASTEXITCODE -ne 0) { throw "Extraction source impossible" }
                    Remove-Item devsecops-source.tar.gz -Force
                    $date = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
                    $previousPreference = $ErrorActionPreference
                    try {
                        $ErrorActionPreference = "Continue"
                        podman build --pull=never --build-arg "VCS_REF=$env:SOURCE_REVISION" --build-arg "BUILD_DATE=$date" -t $env:JUICE_IMAGE -f source/Dockerfile.devsecops source
                        $buildStatus = $LASTEXITCODE
                    } finally {
                        $ErrorActionPreference = $previousPreference
                    }
                    if ($buildStatus -ne 0) { throw "Construction Podman en echec" }
                    $id = podman image inspect --format '{{.Id}}' $env:JUICE_IMAGE
                    if ($LASTEXITCODE -ne 0 -or !$id) { throw "Image introuvable" }
                    $user = podman image inspect --format '{{.Config.User}}' $env:JUICE_IMAGE
                    if ($LASTEXITCODE -ne 0 -or $user -ne '65532') { throw "Utilisateur image inattendu" }
                    @{ image = $env:JUICE_IMAGE; imageId = $id; revision = $env:SOURCE_REVISION; user = $user } | ConvertTo-Json | Set-Content image-metadata.json -Encoding UTF8
                    Write-Host "Image construite : $env:JUICE_IMAGE ($id)"
                '''
                archiveArtifacts artifacts: 'image-metadata.json', fingerprint: true
            }
        }

        stage('Analyse de securite Trivy') {
            agent {
                label 'windows-podman'
            }

            options {
                timeout(time: 30, unit: 'MINUTES')
                skipDefaultCheckout()
            }

            steps {
                echo 'Demarrage du scan Trivy'

                bat 'podman --version'

                bat 'podman run --rm docker.io/aquasec/trivy:latest --version'

                powershell '''
                    $ErrorActionPreference = "Stop"
                    $archive = Join-Path (Get-Location).Path "juice-shop-ci.tar"
                    $mountPath = (Get-Location).Path.Replace([char]92, [char]47)
                    Remove-Item trivy-report.json -Force -ErrorAction SilentlyContinue
                    try {
                        podman save --format docker-archive -o $archive $env:JUICE_IMAGE
                        if ($LASTEXITCODE -ne 0) { throw "Export image impossible" }
                        $previousPreference = $ErrorActionPreference
                        try {
                            $ErrorActionPreference = "Continue"
                            podman run --rm -v trivy-cache:/root/.cache/ -v "${mountPath}:/reports:ro" docker.io/aquasec/trivy:latest image --input /reports/juice-shop-ci.tar --scanners vuln --severity HIGH,CRITICAL --exit-code 0 --format json | Out-File -Encoding utf8 trivy-report.json
                            $scanStatus = $LASTEXITCODE
                        } finally {
                            $ErrorActionPreference = $previousPreference
                        }
                        if ($scanStatus -ne 0) { throw "Scan Trivy en echec" }
                    } finally {
                        Remove-Item $archive -Force -ErrorAction SilentlyContinue
                    }
                '''

                powershell '''
                    $ErrorActionPreference = "Stop"

                    $report = Get-Content trivy-report.json -Raw |
                        ConvertFrom-Json

                    if ($report.SchemaVersion -ne 2 -or !$report.Results) {
                        throw "Rapport Trivy invalide"
                    }

                    $vulns = @($report.Results |
                        ForEach-Object { $_.Vulnerabilities } |
                        Where-Object { $_ -ne $null })

                    $high = @($vulns | Where-Object {
                        $_.Severity -eq "HIGH"
                    }).Count

                    $critical = @($vulns | Where-Object {
                        $_.Severity -eq "CRITICAL"
                    }).Count

                    Write-Host "================================"
                    Write-Host "RESULTATS DU SCAN TRIVY"
                    Write-Host "================================"
                    Write-Host "Total : $($vulns.Count)"
                    Write-Host "HIGH : $high"
                    Write-Host "CRITICAL : $critical"
                    Write-Host "================================"
                '''

                archiveArtifacts(
                    artifacts: 'trivy-report.json',
                    fingerprint: true
                )

                echo 'Scan Trivy termine avec succes'
            }
        }

        stage('Tests API Newman') {
            agent {
                label 'windows-podman'
            }

            options {
                timeout(time: 15, unit: 'MINUTES')
                skipDefaultCheckout()
            }

            steps {
                deleteDir()
                unstash 'newman-inputs'
                echo 'Fichiers Postman recuperes sans clonage Git'

                echo 'Verification de Newman'

                bat 'node --version'
                bat 'npm.cmd --version'
                bat 'newman.cmd --version'

                powershell '''
                    $ErrorActionPreference = "Stop"

                    $collection = "tests-appsec/postman/juice-shop-newman-safe.postman_collection.json"
                    $environment = "tests-appsec/postman/Juice Shop Local.postman_environment.json"

                    if (!(Test-Path $collection)) {
                        throw "Collection Postman introuvable"
                    }

                    if (!(Test-Path $environment)) {
                        throw "Environnement Postman introuvable"
                    }

                    $container = "juice-shop-ci-$env:BUILD_NUMBER"
                    $port = 3100
                    $containerStarted = $false

                    try {
                        podman run -d --name $container `
                            -p "127.0.0.1:${port}:3000" `
                            --pull=never $env:JUICE_IMAGE

                        if ($LASTEXITCODE -ne 0) {
                            throw "Impossible de demarrer Juice Shop"
                        }

                        $containerStarted = $true
                        $baseUrl = "http://127.0.0.1:$port"
                        $ready = $false

                        for ($i = 0; $i -lt 60; $i++) {
                            try {
                                $response = Invoke-WebRequest `
                                    -Uri "$baseUrl/api/Products" `
                                    -UseBasicParsing `
                                    -TimeoutSec 3

                                if ($response.StatusCode -eq 200) {
                                    $ready = $true
                                    break
                                }
                            } catch {
                                Start-Sleep -Seconds 2
                            }
                        }

                        if (!$ready) {
                            throw "Juice Shop indisponible"
                        }

                        $testEmail = "ci-$([guid]::NewGuid().ToString('N'))@juice.local"
                        $testPassword = "CiAa1!$([guid]::NewGuid().ToString('N'))"

                        New-Item -ItemType Directory `
                            -Path "reports/newman" `
                            -Force | Out-Null

                        Write-Host "================================"
                        Write-Host "DEMARRAGE DES TESTS API NEWMAN"
                        Write-Host "================================"

                        newman.cmd run $collection `
                            -e $environment `
                            --env-var "baseUrl=$baseUrl" `
                            --env-var "testEmail=$testEmail" `
                            --env-var "testPassword=$testPassword" `
                            --env-var "testSecurityAnswer=LocalTest" `
                            --ignore-redirects `
                            --reporters junit `
                            --reporter-junit-export "reports/newman/newman-raw.xml"

                        $newmanStatus = $LASTEXITCODE

                        $rawReport = "reports/newman/newman-raw.xml"

                        if (!(Test-Path $rawReport)) {
                            throw "Rapport Newman introuvable"
                        }

                        [xml]$report = Get-Content $rawReport -Raw

                        $cases = @($report.SelectNodes("//testcase"))

                        if ($cases.Count -eq 0) {
                            throw "Rapport Newman vide"
                        }

                        $safeReport = New-Object System.Xml.XmlDocument
                        $suite = $safeReport.CreateElement("testsuite")
                        $suite.SetAttribute("name", "Newman API Tests")
                        $suite.SetAttribute("tests", [string]$cases.Count)
                        [void]$safeReport.AppendChild($suite)

                        $failed = 0
                        $index = 0

                        foreach ($case in $cases) {
                            $index++

                            $test = $safeReport.CreateElement("testcase")
                            $test.SetAttribute("classname", "JuiceShop.API")
                            $test.SetAttribute("name", "Test API $index")

                            if ($case.SelectSingleNode("failure|error")) {
                                $failed++

                                $failure = $safeReport.CreateElement("failure")
                                $failure.SetAttribute("message", "Assertion API en echec")
                                [void]$test.AppendChild($failure)
                            }

                            if ($case.SelectSingleNode("skipped")) {
                                [void]$test.AppendChild(
                                    $safeReport.CreateElement("skipped")
                                )
                            }

                            [void]$suite.AppendChild($test)
                        }

                        $suite.SetAttribute("failures", [string]$failed)

                        $safeReport.Save(
                            (Join-Path (Get-Location).Path "reports/newman/newman-report.xml")
                        )

                        Remove-Item $rawReport -Force

                        Write-Host "================================"
                        Write-Host "RESULTATS NEWMAN"
                        Write-Host "================================"
                        Write-Host "Tests : $($cases.Count)"
                        Write-Host "Echecs : $failed"
                        Write-Host "================================"

                        if ($newmanStatus -ne 0 -or $failed -gt 0) {
                            throw "Echec des tests API Newman"
                        }

                    } finally {
                        Remove-Item "reports/newman/newman-raw.xml" `
                            -Force -ErrorAction SilentlyContinue

                        if ($containerStarted) {
                            podman rm -f $container 2>$null | Out-Null
                        }
                    }
                '''
            }

            post {
                always {
                    script {
                        if (fileExists('reports/newman/newman-report.xml')) {
                            junit 'reports/newman/newman-report.xml'

                            archiveArtifacts(
                                artifacts: 'reports/newman/newman-report.xml',
                                fingerprint: true
                            )
                        } else {
                            echo 'Aucun rapport Newman disponible'
                        }
                    }
                }
            }
        }
        stage('OWASP ZAP Baseline') {
            agent { label 'windows-podman' }
            options {
                timeout(time: 20, unit: 'MINUTES')
                skipDefaultCheckout()
            }
            steps {
                powershell '''
                    $ErrorActionPreference = "Stop"
                    $suffix = "$env:BUILD_NUMBER-$([guid]::NewGuid().ToString('N').Substring(0,8))"
                    $network = "zap-net-$suffix"
                    $target = "juice-zap-$suffix"
                    $scanner = "zap-scan-$suffix"
                    $volume = "zap-reports-$suffix"
                    $zapImage = "ghcr.io/zaproxy/zaproxy:stable"
                    $juiceImage = $env:JUICE_IMAGE
                    $reportDir = Join-Path (Get-Location).Path "reports/zap"

                    function Invoke-Podman {
                        & podman @args
                        if ($LASTEXITCODE -ne 0) {
                            throw "Erreur Podman : $($args[0])"
                        }
                    }

                    if (Test-Path $reportDir) {
                        Remove-Item $reportDir -Recurse -Force
                    }
                    New-Item -ItemType Directory -Path $reportDir -Force | Out-Null
                    $networkCreated = $false
                    $volumeCreated = $false
                    $targetCreated = $false
                    $scannerCreated = $false
                    try {
                        Invoke-Podman network create --internal $network
                        $networkCreated = $true
                        Invoke-Podman volume create $volume
                        $volumeCreated = $true
                        Invoke-Podman run -d --name $target --network $network --pull=never $juiceImage
                        $targetCreated = $true
                        $targetUrl = "http://${target}:3000"
                        $ready = $false
                        for ($i = 0; $i -lt 30; $i++) {
                            $httpCode = podman run --rm --network $network --pull=never $zapImage curl -s -o /dev/null -w "%{http_code}" --max-time 5 $targetUrl
                            if ($LASTEXITCODE -eq 0 -and $httpCode -eq "200") {
                                $ready = $true
                                break
                            }
                            Start-Sleep -Seconds 3
                        }
                        if (!$ready) { throw "Juice Shop indisponible pour ZAP" }

                        Invoke-Podman create --name $scanner --network $network --pull=never -v "${volume}:/zap/wrk:U" $zapImage zap-baseline.py -t $targetUrl -m 1 -T 5 -r zap-report.html -J zap-report.json
                        $scannerCreated = $true
                        podman start -a $scanner
                        $attachStatus = $LASTEXITCODE
                        $state = Invoke-Podman inspect --format '{{.State.Status}}' $scanner
                        if ($state -ne 'exited') { throw "Scan ZAP non termine" }
                        $zapStatus = [int](Invoke-Podman inspect --format '{{.State.ExitCode}}' $scanner)
                        Write-Host "Code ZAP : $zapStatus ; code attachement : $attachStatus"
                        if ($zapStatus -notin @(0,1,2) -or $attachStatus -notin @(0,1,2)) {
                            throw "Erreur technique ZAP"
                        }
                        Invoke-Podman cp "${scanner}:/zap/wrk/zap-report.html" "$reportDir/zap-report.html"
                        Invoke-Podman cp "${scanner}:/zap/wrk/zap-report.json" "$reportDir/zap-report.json"
                        $report = Get-Content "$reportDir/zap-report.json" -Raw | ConvertFrom-Json
                        if (!$report.site -or !(Get-Item "$reportDir/zap-report.html").Length) {
                            throw "Rapports ZAP invalides"
                        }
                        $alerts = @($report.site | ForEach-Object { $_.alerts } | Where-Object { $_ -ne $null })
                        Write-Host "RESULTATS OWASP ZAP : $($alerts.Count) alertes"
                        foreach ($risk in @(3,2,1,0)) {
                            $count = @($alerts | Where-Object { $_.riskcode -eq $risk }).Count
                            Write-Host "Risque $risk : $count"
                        }
                        $alerts | Select-Object alert,riskdesc,count | Format-Table -AutoSize
                    } finally {
                        $cleanupFailed = $false
                        if ($scannerCreated) {
                            podman rm -f $scanner | Out-Null
                            if ($LASTEXITCODE -ne 0) { $cleanupFailed = $true }
                        }
                        if ($targetCreated) {
                            podman rm -f $target | Out-Null
                            if ($LASTEXITCODE -ne 0) { $cleanupFailed = $true }
                        }
                        if ($volumeCreated) {
                            podman volume rm $volume | Out-Null
                            if ($LASTEXITCODE -ne 0) { $cleanupFailed = $true }
                        }
                        if ($networkCreated) {
                            podman network rm $network | Out-Null
                            if ($LASTEXITCODE -ne 0) { $cleanupFailed = $true }
                        }
                        if ($cleanupFailed) { throw "Nettoyage ZAP incomplet" }
                    }
                    exit 0
                '''
                archiveArtifacts artifacts: 'reports/zap/zap-report.html,reports/zap/zap-report.json', fingerprint: true
            }
        }

        stage('Analyse DAST Nuclei') {
            agent { label 'windows-podman' }

            options {
                timeout(time: 15, unit: 'MINUTES')
                skipDefaultCheckout()
            }

            steps {
                powershell '''
                    $ErrorActionPreference = "Stop"

                    $suffix = "$env:BUILD_NUMBER-$([guid]::NewGuid().ToString('N').Substring(0,8))"
                    $network = "nuclei-net-$suffix"
                    $target = "juice-nuclei-$suffix"
                    $scanner = "nuclei-scan-$suffix"

                    $image = "docker.io/projectdiscovery/nuclei:latest"
                    $juiceImage = $env:JUICE_IMAGE
                    $reportDir = Join-Path (Get-Location).Path "reports/nuclei"

                    function Invoke-Podman {
                        & podman @args
                        if ($LASTEXITCODE -ne 0) {
                            throw "Erreur Podman : $($args[0])"
                        }
                    }

                    if (Test-Path $reportDir) {
                        Remove-Item $reportDir -Recurse -Force
                    }

                    New-Item -ItemType Directory -Path $reportDir -Force | Out-Null

                    Invoke-Podman volume inspect nuclei-templates | Out-Null

                    $networkCreated = $false
                    $targetCreated = $false
                    $scannerCreated = $false

                    try {
                        Invoke-Podman network create --internal $network
                        $networkCreated = $true

                        Invoke-Podman run -d --name $target --network $network --pull=never $juiceImage
                        $targetCreated = $true

                        $targetUrl = "http://${target}:3000"
                        $ready = $false

                        for ($i = 0; $i -lt 30; $i++) {
                            $httpCode = podman run --rm --network $network --pull=never ghcr.io/zaproxy/zaproxy:stable curl -s -o /dev/null -w "%{http_code}" --max-time 5 $targetUrl

                            if ($LASTEXITCODE -eq 0 -and $httpCode -eq "200") {
                                $ready = $true
                                break
                            }

                            Start-Sleep -Seconds 3
                        }

                        if (!$ready) {
                            throw "Juice Shop indisponible pour Nuclei"
                        }

                        Invoke-Podman create --name $scanner --network $network --pull=never -v nuclei-templates:/root/nuclei-templates:ro $image -u $targetUrl -t /root/nuclei-templates/http -tags "tech,headers" -pt http -etags "intrusive,dos,fuzz,bruteforce" -dut -duc -ni -dr -rl 10 -c 5 -stats -jsonl -omit-raw -omit-template -nc -o /tmp/nuclei-report.jsonl

                        $scannerCreated = $true

                        podman start -a $scanner
                        $attachStatus = $LASTEXITCODE

                        $state = Invoke-Podman inspect --format '{{.State.Status}}' $scanner

                        if ($state -ne "exited") {
                            throw "Scan Nuclei non termine"
                        }

                        $scanStatus = [int](Invoke-Podman inspect --format '{{.State.ExitCode}}' $scanner)

                        if ($scanStatus -ne 0 -or $attachStatus -ne 0) {
                            throw "Erreur technique Nuclei"
                        }
                        # Capture native stderr without treating scanner diagnostics as fatal.
                        $previousPreference = $ErrorActionPreference
                        try {
                            $ErrorActionPreference = "Continue"
                            podman logs $scanner 2>&1 |
                                ForEach-Object { $_.ToString() } |
                                Out-File "$reportDir/nuclei-scan.log" -Encoding utf8
                            $logsStatus = $LASTEXITCODE
                        } finally {
                            $ErrorActionPreference = $previousPreference
                        }

                        if ($logsStatus -ne 0) {
                            throw "Impossible de recuperer les logs Nuclei"
                        }

                        $log = Get-Content "$reportDir/nuclei-scan.log" -Raw

                        if ($log -notmatch "Scan completed") {
                            throw "Fin du scan Nuclei non confirmee"
                        }

                        if ($log -match 'Could not read nuclei-ignore file') {
                            Write-Warning "Configuration nuclei-ignore absente : couverture du scan a verifier"
                        }

                        $reportFile = "$reportDir/nuclei-report.jsonl"

                        podman cp "${scanner}:/tmp/nuclei-report.jsonl" $reportFile

                        if ($LASTEXITCODE -ne 0) {
                            if ($log -match "No results found|0 matches found") {
                                New-Item -ItemType File -Path $reportFile -Force | Out-Null
                            } else {
                                throw "Rapport Nuclei introuvable"
                            }
                        }

                        $results = @(Get-Content $reportFile |
                            Where-Object { $_.Trim() } |
                            ForEach-Object { $_ | ConvertFrom-Json })

                        Write-Host "================================"
                        Write-Host "RESULTATS NUCLEI"
                        Write-Host "================================"
                        Write-Host "Total : $($results.Count)"

                        foreach ($severity in @("critical","high","medium","low","info")) {
                            $count = @($results | Where-Object {
                                $_.info.severity -eq $severity
                            }).Count

                            Write-Host "${severity} : $count"
                        }

                        $summary = @{
                            scanner = "Nuclei"
                            build = $env:BUILD_NUMBER
                            ignoreConfigMissing = ($log -match "Could not read nuclei-ignore file")
                            total = $results.Count
                            critical = @($results | Where-Object { $_.info.severity -eq "critical" }).Count
                            high = @($results | Where-Object { $_.info.severity -eq "high" }).Count
                            medium = @($results | Where-Object { $_.info.severity -eq "medium" }).Count
                            low = @($results | Where-Object { $_.info.severity -eq "low" }).Count
                            info = @($results | Where-Object { $_.info.severity -eq "info" }).Count
                        }

                        $summary | ConvertTo-Json |
                            Set-Content "$reportDir/nuclei-summary.json" -Encoding UTF8

                    } finally {
                        $cleanupFailed = $false

                        if ($scannerCreated) {
                            podman rm -f $scanner | Out-Null
                            if ($LASTEXITCODE -ne 0) { $cleanupFailed = $true }
                        }

                        if ($targetCreated) {
                            podman rm -f $target | Out-Null
                            if ($LASTEXITCODE -ne 0) { $cleanupFailed = $true }
                        }

                        if ($networkCreated) {
                            podman network rm $network | Out-Null
                            if ($LASTEXITCODE -ne 0) { $cleanupFailed = $true }
                        }

                        if ($cleanupFailed) {
                            throw "Nettoyage Nuclei incomplet"
                        }
                    }

                    exit 0
                '''

                archiveArtifacts(
                    artifacts: 'reports/nuclei/*',
                    fingerprint: true
                )
            }
        }

        stage('Decision de promotion') {
            steps {
                script {
                    if (env.SECURITY_GATE_STATUS == 'SUCCESS' && env.PROMOTION_ALLOWED == 'true') {
                        echo "Promotion autorisee : Security Gate GitHub Actions = SUCCESS pour ${env.SOURCE_REVISION}"
                    } else {
                        error("Promotion/deploiement bloque : Security Gate GitHub Actions = ${env.SECURITY_GATE_STATUS} pour ${env.SOURCE_REVISION}")
                    }
                }
            }
        }
    }

    post {

        always {
            script {

                def status = currentBuild.currentResult ?: 'UNKNOWN'
                def branch = env.GIT_BRANCH ?: 'riham-security'
                def shortSha = env.SOURCE_REVISION ? env.SOURCE_REVISION.take(9) : 'inconnu'
                def gateStatus = env.SECURITY_GATE_STATUS ?: 'NON VERIFIE'
                def promotion = (env.PROMOTION_ALLOWED == 'true') ? 'AUTORISEE' : 'BLOQUEE'

                echo "Statut du build : ${status}"

                def message = groovy.json.JsonOutput.toJson([
                    username: 'Jenkins DevSecOps',
                    content: """Projet : OWASP Juice Shop
Pipeline : ${env.JOB_NAME}
Build : #${env.BUILD_NUMBER}
Commit : ${shortSha}
Statut : ${status}
Security Gate GHA : ${gateStatus}
Promotion : ${promotion}
Branche : ${branch}"""
                ])

                def sendDiscord = { String payload ->
                    writeFile file: 'discord-payload.json', text: payload
                    try {
                        withCredentials([
                            string(
                                credentialsId: 'discord-webhook',
                                variable: 'DISCORD_WEBHOOK'
                            )
                        ]) {
                            sh '''
                                set +x
                                curl --fail --silent \
                                    --retry 2 --retry-delay 3 \
                                    --connect-timeout 10 --max-time 30 \
                                    -H "Content-Type: application/json" \
                                    --data-binary @discord-payload.json \
                                    "$DISCORD_WEBHOOK" > /dev/null 2>&1
                            '''
                        }
                        echo 'Notification Discord envoyee'
                    } finally {
                        sh 'rm -f discord-payload.json'
                    }
                }

                try {
                    if (env.WORKSPACE) {
                        sendDiscord(message)
                    } else {
                        echo 'Workspace indisponible : envoi Discord via le noeud built-in'
                        node('built-in') {
                            sendDiscord(message)
                        }
                    }
                } catch (Exception e) {
                    if (e.toString().contains('MissingContextVariableException')) {
                        echo 'Contexte workspace manquant : tentative Discord sur le noeud built-in'
                        try {
                            node('built-in') {
                                sendDiscord(message)
                            }
                        } catch (Exception fallbackError) {
                            echo "Echec de la notification Discord (fallback) : ${fallbackError.getClass().getSimpleName()}"
                        }
                    } else {
                        echo "Echec de la notification Discord : ${e.getClass().getSimpleName()}"
                    }
                }
            }
        }

        success {
            echo 'Pipeline executee avec succes'
        }

        failure {
            echo 'Echec de la pipeline'
        }
    }
}
