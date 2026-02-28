#!/usr/bin/env groovy

library identifier: 'jenkins-shared-library@master', retriever: modernSCM(
  [$class: 'GitSCMSource',
   remote: 'https://gitlab.com/twn-devops-bootcamp/latest/12-terraform/jenkins-shared-library.git',
   credentialsId: 'gitlab_credentials'
  ]
)

pipeline {
  agent any

  tools {
    maven 'maven-3.9'
  }

  environment {
    IMAGE_NAME = 'wbennett/java-maven-app'
  }

  stages {
    stage("build app") {
      steps {
        script {
          echo 'building application jar...'
          buildJar()
        }
      }
    }

    stage("build image") {
      steps {
        script {
          echo 'building docker image...'
          buildImage(env.IMAGE_NAME)
          dockerLogin()
          dockerPush(env.IMAGE_NAME)
        }
      }
    }

    stage("provision server") {
      environment {
        TF_VAR_env_prefix = 'test'
      }
      steps {
        withCredentials([
          string(credentialsId: 'jenkins_tf_aws_access_key_id', variable: 'AWS_ACCESS_KEY_ID'),
          string(credentialsId: 'jenkins_tf_aws_secret_access_key', variable: 'AWS_SECRET_ACCESS_KEY')
        ]) {
          script {
            dir('terraform') {
              sh 'aws sts get-caller-identity'
              sh 'rm -rf .terraform'
              sh 'terraform init'
              sh 'terraform apply --auto-approve'

              env.EC2_PUBLIC_IP = sh(
                script: "terraform output -raw ec2-public_ip",
                returnStdout: true
              ).trim()

              echo "EC2_PUBLIC_IP = ${env.EC2_PUBLIC_IP}"
            }
          }
        }
      }
    }

    stage("deploy") {
      environment {
        DOCKER_CREDS = credentials('docker-hub-repo')
      }
      steps {
        script {
          echo "waiting for EC2 server to initialize"
          sleep(time: 75, unit: "SECONDS")

          echo 'deploying docker image to EC2...'
          echo "${env.EC2_PUBLIC_IP}"

          def shellCmd = "bash ./server-cmds.sh ${env.IMAGE_NAME} ${DOCKER_CREDS_USR} ${DOCKER_CREDS_PSW}"
          def ec2Instance = "ec2-user@${env.EC2_PUBLIC_IP}"

          sshagent(['server-ssh-key']) {
            sh "scp -o StrictHostKeyChecking=no server-cmds.sh ${ec2Instance}:/home/ec2-user"
            sh "scp -o StrictHostKeyChecking=no docker-compose.yaml ${ec2Instance}:/home/ec2-user"
            sh "ssh -o StrictHostKeyChecking=no ${ec2Instance} ${shellCmd}"
          }
        }
      }
    }
  }
}