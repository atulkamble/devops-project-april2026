// ============================================
// Jenkins CI/CD Pipeline
// Enterprise DevOps Project
// ============================================

pipeline {
    agent any

    environment {
        AWS_REGION       = 'us-east-1'
        ECR_REGISTRY     = credentials('ecr-registry-url')   // e.g., 123456789.dkr.ecr.us-east-1.amazonaws.com
        ECR_REPO         = 'devops-project-dev'
        EKS_CLUSTER_NAME = 'devops-project-dev-cluster'
        IMAGE_TAG        = "${env.BUILD_NUMBER}-${env.GIT_COMMIT?.take(7) ?: 'unknown'}"
        DOCKER_IMAGE     = "${ECR_REGISTRY}/${ECR_REPO}:${IMAGE_TAG}"
        K8S_NAMESPACE    = 'production'
    }

    options {
        timeout(time: 30, unit: 'MINUTES')
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '10'))
        timestamps()
    }

    stages {
        // ========================================
        // Stage 1: Checkout Source Code
        // ========================================
        stage('Checkout') {
            steps {
                checkout scm
                script {
                    env.GIT_COMMIT_MSG = sh(script: 'git log -1 --pretty=%B', returnStdout: true).trim()
                    env.GIT_AUTHOR = sh(script: 'git log -1 --pretty=%an', returnStdout: true).trim()
                }
                echo "Building commit: ${env.GIT_COMMIT} by ${env.GIT_AUTHOR}"
            }
        }

        // ========================================
        // Stage 2: Install Dependencies
        // ========================================
        stage('Install Dependencies') {
            steps {
                dir('app') {
                    sh 'npm ci'
                }
            }
        }

        // ========================================
        // Stage 3: Run Tests
        // ========================================
        stage('Test') {
            steps {
                dir('app') {
                    sh 'npm test'
                }
            }
            post {
                always {
                    junit allowEmptyResults: true, testResults: 'app/test-results/*.xml'
                }
            }
        }

        // ========================================
        // Stage 4: Code Quality (Lint)
        // ========================================
        stage('Lint') {
            steps {
                dir('app') {
                    sh 'npm run lint || true'
                }
            }
        }

        // ========================================
        // Stage 5: Docker Build
        // ========================================
        stage('Docker Build') {
            steps {
                script {
                    sh "docker build -t ${DOCKER_IMAGE} -t ${ECR_REGISTRY}/${ECR_REPO}:latest ."
                }
            }
        }

        // ========================================
        // Stage 6: Security Scan (Trivy)
        // ========================================
        stage('Security Scan') {
            steps {
                script {
                    sh """
                        docker run --rm \
                          -v /var/run/docker.sock:/var/run/docker.sock \
                          aquasec/trivy:latest image \
                          --exit-code 0 \
                          --severity HIGH,CRITICAL \
                          --no-progress \
                          ${DOCKER_IMAGE}
                    """
                }
            }
        }

        // ========================================
        // Stage 7: Push to ECR
        // ========================================
        stage('Push to ECR') {
            steps {
                script {
                    sh """
                        aws ecr get-login-password --region ${AWS_REGION} | \
                        docker login --username AWS --password-stdin ${ECR_REGISTRY}

                        docker push ${DOCKER_IMAGE}
                        docker push ${ECR_REGISTRY}/${ECR_REPO}:latest
                    """
                }
            }
        }

        // ========================================
        // Stage 8: Deploy to EKS
        // ========================================
        stage('Deploy to EKS') {
            steps {
                script {
                    sh """
                        aws eks update-kubeconfig --name ${EKS_CLUSTER_NAME} --region ${AWS_REGION}

                        kubectl set image deployment/devops-app \
                          devops-app=${DOCKER_IMAGE} \
                          -n ${K8S_NAMESPACE}

                        kubectl rollout status deployment/devops-app \
                          -n ${K8S_NAMESPACE} \
                          --timeout=300s
                    """
                }
            }
        }

        // ========================================
        // Stage 9: Smoke Tests
        // ========================================
        stage('Smoke Test') {
            steps {
                script {
                    sh """
                        sleep 15

                        APP_URL=\$(kubectl get svc devops-app-service \
                          -n ${K8S_NAMESPACE} \
                          -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')

                        HTTP_STATUS=\$(curl -s -o /dev/null -w "%{http_code}" "http://\${APP_URL}/health" || echo "000")

                        if [ "\${HTTP_STATUS}" != "200" ]; then
                            echo "Smoke test FAILED — HTTP status: \${HTTP_STATUS}"
                            exit 1
                        fi

                        echo "Smoke test PASSED — HTTP 200 OK"
                    """
                }
            }
        }
    }

    post {
        success {
            echo "Pipeline SUCCESS — Image: ${DOCKER_IMAGE}"
            // Slack notification (uncomment and configure)
            // slackSend(
            //     color: 'good',
            //     message: "✅ Build #${env.BUILD_NUMBER} SUCCESS\nCommit: ${env.GIT_COMMIT_MSG}\nAuthor: ${env.GIT_AUTHOR}\nImage: ${DOCKER_IMAGE}"
            // )
        }
        failure {
            echo "Pipeline FAILED at stage: ${env.STAGE_NAME}"
            // slackSend(
            //     color: 'danger',
            //     message: "❌ Build #${env.BUILD_NUMBER} FAILED at ${env.STAGE_NAME}\nCommit: ${env.GIT_COMMIT_MSG}\nAuthor: ${env.GIT_AUTHOR}"
            // )
        }
        always {
            cleanWs()
            sh 'docker system prune -f || true'
        }
    }
}
