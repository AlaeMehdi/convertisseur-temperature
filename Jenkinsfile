// Pipeline CI/CD : GitHub -> tests -> image Docker -> Docker Hub
pipeline {
    agent any

    options {
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '20'))
    }

    // Bonus : vérifie le dépôt GitHub toutes les 5 minutes
    triggers {
        pollSCM('H/5 * * * *')
    }

    environment {
        // Identifiant Docker Hub (public, ce n'est PAS un secret)
        DOCKERHUB_USER = 'alaymehdi33'
        IMAGE          = "${DOCKERHUB_USER}/convertisseur-temperature"
        TEST_CONTAINER = "convertisseur-test-${BUILD_NUMBER}"
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm
                sh 'git log -1 --pretty=format:"Dernier commit : %h | %an | %ad | %s%n" --date=short'
            }
        }

        stage('Installation') {
            steps {
                sh '''
                    python3 -m venv venv
                    . venv/bin/activate
                    pip install --quiet --upgrade pip
                    pip install --quiet -r requirements.txt
                    pip list | grep -i -E "streamlit|pytest"
                '''
            }
        }

        stage('Tests unitaires') {
            steps {
                sh '''
                    . venv/bin/activate
                    mkdir -p rapports
                    pytest -v --junitxml=rapports/junit.xml
                '''
            }
            post {
                // Le rapport est publié même si un test échoue
                always {
                    junit allowEmptyResults: false, testResults: 'rapports/junit.xml'
                }
            }
        }

        stage('Build image') {
            steps {
                sh '''
                    docker build -t "$IMAGE:$BUILD_NUMBER" -t "$IMAGE:latest" .
                    docker images "$IMAGE"
                '''
            }
        }

        stage("Test de l'image") {
            steps {
                sh '''
                    docker run -d --name "$TEST_CONTAINER" "$IMAGE:$BUILD_NUMBER"
                    for i in $(seq 1 30); do
                        if docker exec "$TEST_CONTAINER" python -c "import urllib.request; print(urllib.request.urlopen('http://localhost:8501/_stcore/health', timeout=2).read().decode())"; then
                            echo "L'application répond dans le conteneur."
                            exit 0
                        fi
                        sleep 2
                    done
                    echo "L'application ne répond pas :"
                    docker logs "$TEST_CONTAINER"
                    exit 1
                '''
            }
            post {
                // Le conteneur de test est supprimé, même si le test échoue
                always {
                    sh 'docker rm -f "$TEST_CONTAINER" || true'
                }
            }
        }

        stage('Push Docker Hub') {
            steps {
                // Le token est lu depuis le credential Jenkins "dockerhub" : il n'apparaît jamais dans le code
                withCredentials([usernamePassword(credentialsId: 'dockerhub',
                                                  usernameVariable: 'DOCKERHUB_LOGIN',
                                                  passwordVariable: 'DOCKERHUB_TOKEN')]) {
                    sh 'echo "$DOCKERHUB_TOKEN" | docker login -u "$DOCKERHUB_LOGIN" --password-stdin'
                }
                sh '''
                    docker push "$IMAGE:$BUILD_NUMBER"
                    docker push "$IMAGE:latest"
                '''
            }
        }
    }

    post {
        always {
            // Déconnexion systématique, même en cas d'échec
            sh 'docker logout || true'
            // Bonus : libérer l'espace disque (les images restent sur Docker Hub)
            sh 'docker rmi "$IMAGE:$BUILD_NUMBER" || true'
        }
        success {
            echo "Image publiée : https://hub.docker.com/r/${IMAGE}/tags (tags ${BUILD_NUMBER} et latest)"
        }
        failure {
            echo "Pipeline en échec : aucune image n'a été poussée sur Docker Hub."
        }
    }
}
