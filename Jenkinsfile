pipeline {
    // Docker є лише на Jenkins Master (вбудований вузол)
    agent { label 'built-in' }

    environment {
        PACKAGE_NAME = 'count-files'
        // Завдання 5: кожна збірка має власну версію
        PACKAGE_VERSION = "1.0.${env.BUILD_NUMBER}"
    }

    parameters {
        string(name: 'NOTIFY_EMAIL', defaultValue: '', description: 'Email для сповіщень (потрібен налаштований SMTP)')
        string(name: 'GIT_CREDENTIALS', defaultValue: '', description: 'ID облікових даних GitHub для відправки тега')
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
                sh 'ls -la'
            }
        }

        stage('Test Script') {
            steps {
                sh 'chmod +x count_files.sh'
                sh 'bash -n count_files.sh'
                sh './count_files.sh'
            }
        }

        // Завдання 1
        stage('ShellCheck') {
            agent {
                docker {
                    image 'koalaman/shellcheck-alpine:stable'
                    reuseNode true
                }
            }
            steps {
                sh 'shellcheck count_files.sh'
            }
        }

        // Завдання 2
        stage('Build Packages') {
            parallel {
                stage('Build RPM') {
                    agent {
                        docker {
                            image 'fedora:latest'
                            args '-u root'
                            reuseNode true
                        }
                    }
                    steps {
                        sh '''
                            export HOME=/root
                            dnf install -y rpm-build rpmdevtools
                            rpmdev-setuptree
                            mkdir -p ~/rpmbuild/SOURCES/${PACKAGE_NAME}-${PACKAGE_VERSION}
                            cp count_files.sh ~/rpmbuild/SOURCES/${PACKAGE_NAME}-${PACKAGE_VERSION}/
                            cd ~/rpmbuild/SOURCES
                            tar czvf ${PACKAGE_NAME}-${PACKAGE_VERSION}.tar.gz ${PACKAGE_NAME}-${PACKAGE_VERSION}
                            cp ${WORKSPACE}/packaging/rpm/count-files.spec ~/rpmbuild/SPECS/
                            sed -i "s/^Version:.*/Version: ${PACKAGE_VERSION}/" ~/rpmbuild/SPECS/count-files.spec
                            rpmbuild -ba ~/rpmbuild/SPECS/count-files.spec
                            cp ~/rpmbuild/RPMS/noarch/*.rpm ${WORKSPACE}/
                            chown 1000:1000 ${WORKSPACE}/*.rpm
                        '''
                    }
                }

                stage('Build DEB') {
                    agent {
                        docker {
                            image 'ubuntu:latest'
                            args '-u root'
                            reuseNode true
                        }
                    }
                    steps {
                        sh '''
                            apt-get update
                            apt-get install -y build-essential debhelper devscripts
                            mkdir -p build/${PACKAGE_NAME}-${PACKAGE_VERSION}
                            cp count_files.sh build/${PACKAGE_NAME}-${PACKAGE_VERSION}/
                            cp -r packaging/deb/debian build/${PACKAGE_NAME}-${PACKAGE_VERSION}/
                            cd build/${PACKAGE_NAME}-${PACKAGE_VERSION}
                            sed -i "1s/(.*)/(${PACKAGE_VERSION}-1)/" debian/changelog
                            dpkg-buildpackage -us -uc -b
                            cp ../*.deb ${WORKSPACE}/
                            chown -R 1000:1000 ${WORKSPACE}/build ${WORKSPACE}/*.deb
                        '''
                    }
                }
            }
        }

        stage('Test RPM Installation') {
            agent {
                docker {
                    image 'oraclelinux:8'
                    args '-u root'
                    reuseNode true
                }
            }
            steps {
                sh '''
                    dnf install -y ./${PACKAGE_NAME}-*.rpm
                    count_files
                    rpm -e ${PACKAGE_NAME}
                '''
            }
        }

        stage('Test DEB Installation') {
            agent {
                docker {
                    image 'ubuntu:latest'
                    args '-u root'
                    reuseNode true
                }
            }
            steps {
                sh '''
                    apt-get update
                    apt-get install -y ./${PACKAGE_NAME}_*.deb
                    count_files
                    apt-get remove -y ${PACKAGE_NAME}
                '''
            }
        }

        // Завдання 4: локальні репозиторії в $JENKINS_HOME/repo
        stage('Publish RPM') {
            agent {
                docker {
                    image 'fedora:latest'
                    args '-u root'
                    reuseNode true
                }
            }
            steps {
                sh '''
                    dnf install -y createrepo_c
                    mkdir -p ${JENKINS_HOME}/repo/rpm
                    cp ${PACKAGE_NAME}-*.rpm ${JENKINS_HOME}/repo/rpm/
                    createrepo_c ${JENKINS_HOME}/repo/rpm
                    chown -R 1000:1000 ${JENKINS_HOME}/repo/rpm
                '''
            }
        }

        stage('Publish DEB') {
            agent {
                docker {
                    image 'ubuntu:latest'
                    args '-u root'
                    reuseNode true
                }
            }
            steps {
                sh '''
                    apt-get update
                    apt-get install -y dpkg-dev
                    mkdir -p ${JENKINS_HOME}/repo/deb
                    cp ${PACKAGE_NAME}_*.deb ${JENKINS_HOME}/repo/deb/
                    cd ${JENKINS_HOME}/repo/deb
                    dpkg-scanpackages --multiversion . > Packages
                    gzip -kf Packages
                    chown -R 1000:1000 ${JENKINS_HOME}/repo/deb
                '''
            }
        }

        // Завдання 5: тег build-* не запускає реліз із лабораторної №6
        stage('Git Tag') {
            when {
                expression { params.GIT_CREDENTIALS?.trim() }
            }
            steps {
                withCredentials([gitUsernamePassword(credentialsId: params.GIT_CREDENTIALS)]) {
                    sh '''
                        git tag build-${PACKAGE_VERSION}
                        git push origin build-${PACKAGE_VERSION}
                    '''
                }
            }
        }
    }

    post {
        success {
            archiveArtifacts artifacts: '*.rpm, *.deb'
            echo 'Build completed successfully!'
        }
        failure {
            echo 'Build failed!'
        }
        always {
            // Завдання 3
            script {
                if (params.NOTIFY_EMAIL?.trim()) {
                    catchError(buildResult: currentBuild.currentResult, stageResult: 'UNSTABLE') {
                        mail to: params.NOTIFY_EMAIL,
                             subject: "${env.JOB_NAME} #${env.BUILD_NUMBER}: ${currentBuild.currentResult}",
                             body: "Деталі: ${env.BUILD_URL}"
                    }
                }
            }
            cleanWs()
        }
    }
}
