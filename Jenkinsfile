pipeline {
    agent any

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
                echo 'Connexion Jenkins-GitHub reussie'
                sh 'git rev-parse HEAD'
                sh 'test -f package.json'
                stash name: 'newman-inputs', includes: 'tests-appsec/postman/juice-shop-newman-safe.postman_collection.json,tests-appsec/postman/Juice Shop Local.postman_environment.json'
                echo 'Fichiers Postman sauvegardes'
            }
        }

        stage('Initialisation DevSecOps') {
            steps {
                echo 'Pipeline DevSecOps initialisee'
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

                bat '''
                    podman run --rm ^
                    -v trivy-cache:/root/.cache/ ^
                    docker.io/aquasec/trivy:latest image ^
                    --severity HIGH,CRITICAL ^
                    --exit-code 0 ^
                    --format json ^
                    docker.io/bkimminich/juice-shop:latest > trivy-report.json
                '''

                powershell '''
                    $ErrorActionPreference = "Stop"

                    $report = Get-Content trivy-report.json -Raw |
                        ConvertFrom-Json

                    if ($null -eq $report.SchemaVersion) {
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
                            docker.io/bkimminich/juice-shop:latest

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
    }

    post {

        always {
            script {

                def status = currentBuild.currentResult

                echo "Statut du build : ${status}"

                def message = groovy.json.JsonOutput.toJson([
                    username: 'Jenkins DevSecOps',
                    content: """Projet : OWASP Juice Shop
Pipeline : ${env.JOB_NAME}
Build : #${env.BUILD_NUMBER}
Statut : ${status}
Branche : ${env.GIT_BRANCH}"""
                ])

                writeFile file: 'discord-payload.json', text: message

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
                                --max-time 30 \
                                -H "Content-Type: application/json" \
                                --data-binary @discord-payload.json \
                                "$DISCORD_WEBHOOK" > /dev/null 2>&1
                        '''
                    }

                    echo 'Notification Discord envoyee'

                } catch (Exception e) {
                    echo 'Echec de la notification Discord'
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
