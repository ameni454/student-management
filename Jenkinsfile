pipeline {
    agent any

    tools {
        jdk 'JDK17'
        maven 'M2_HOME'
    }

    triggers {
        pollSCM('H/5 * * * *')
    }

    environment {
        IMAGE = 'amenibensoussia/student-management'
        TAG   = "${BUILD_NUMBER}"
    }

    stages {
        stage('Commit') {
            steps {
                git branch: 'main', url: 'https://github.com/ameni454/student-management.git'
                sh 'git log -1 --pretty=format:"%h - %an : %s"'
            }
        }
        stage('Build') {
            steps {
                sh 'mvn -B clean package -DskipTests'
            }
        }
        stage('Test unitaire') {
            steps {
                sh 'mvn -B test'
            }
            post {
                always {
                    junit 'target/surefire-reports/*.xml'
                }
            }
        }
        stage('Docker Build') {
            steps {
                sh "docker build -t ${IMAGE}:${TAG} -t ${IMAGE}:latest ."
            }
        }
        stage('Docker Push') {
            steps {
                withCredentials([usernamePassword(credentialsId: 'dockerhub-credentials',
                                                  usernameVariable: 'DH_USER',
                                                  passwordVariable: 'DH_TOKEN')]) {
                    // apostrophes : la variable secrète est développée par le shell, pas par Groovy
                    sh 'echo "$DH_TOKEN" | docker login -u "$DH_USER" --password-stdin'
                }
                // retry : la liaison montante est lente/instable, un envoi de couche peut échouer
                retry(10) { sh "docker push ${IMAGE}:${TAG}" }
                retry(10) { sh "docker push ${IMAGE}:latest" }
            }
        }
    }

    post {
        always {
            sh 'docker logout || true'
        }
        success {
            archiveArtifacts artifacts: 'target/*.jar', fingerprint: true
            echo "Succès : image ${IMAGE}:${TAG} publiée sur Docker Hub."
        }
        failure {
            echo 'Échec : consulter la Console Output du stage en rouge.'
        }
    }
}
