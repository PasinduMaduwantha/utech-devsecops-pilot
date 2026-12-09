pipeline {
    agent any

    environment {
        GCP_PROJECT_ID = credentials('gcp-project-id')
        GCP_REGION     = 'asia-southeast1'
        GAR_REPO       = 'utech-pilot-repo'
        SERVICE_NAME   = 'utech-erp-pilot'
        IMAGE_TAG      = "${env.GCP_REGION}-docker.pkg.dev/${env.GCP_PROJECT_ID}/${env.GAR_REPO}/${env.SERVICE_NAME}:${env.BUILD_NUMBER}"
    }

    stages {
        stage('Checkout') {
            steps { checkout scm }
        }
        stage('Build & Test') {
            steps { sh 'mvn -B test' }
        }
        stage('Docker Build') {
            steps { sh "docker build -t ${IMAGE_TAG} ." }
        }
        stage('Trivy Security Scan') {
            steps { sh "trivy image --exit-code 1 --severity CRITICAL,HIGH --ignore-unfixed ${IMAGE_TAG}" }
        }
        stage('Push & Deploy to Cloud Run') {
            steps {
                withCredentials([file(credentialsId: 'gcp-deployer-key', variable: 'GOOGLE_APPLICATION_CREDENTIALS')]) {
                    sh '''
                        gcloud auth activate-service-account --key-file="$GOOGLE_APPLICATION_CREDENTIALS"
                        gcloud auth configure-docker ${GCP_REGION}-docker.pkg.dev --quiet
                        docker push ${IMAGE_TAG}
                        gcloud run deploy ${SERVICE_NAME} --image ${IMAGE_TAG} --region ${GCP_REGION} --quiet
                    '''
                }
            }
        }
    }
}
