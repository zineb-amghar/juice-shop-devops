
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
