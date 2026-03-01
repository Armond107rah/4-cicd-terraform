# 🚀 CI/CD Pipeline with Terraform Infrastructure as Code

> A complete end-to-end DevOps pipeline that builds a Spring Boot Java application, containerizes it with Docker, provisions AWS infrastructure using Terraform, and automatically deploys the app to a dynamically created EC2 instance — all orchestrated by Jenkins.

---

## 📋 Table of Contents

- [Overview](#-overview)
- [Architecture](#-architecture)
- [Project Structure](#-project-structure)
- [Pipeline Flow](#-pipeline-flow)
- [AWS Infrastructure](#-aws-infrastructure)
- [Technologies Used](#-technologies-used)
- [Prerequisites](#-prerequisites)
- [Jenkins Configuration](#-jenkins-configuration)
- [Terraform Variables](#-terraform-variables)
- [Local Development](#-local-development)
- [Security Notes](#-security-notes)

---

## 🌐 Overview

This project demonstrates a modern **GitOps-style CI/CD workflow** integrated with **Infrastructure as Code (IaC)**. Instead of deploying to a pre-existing server, the pipeline dynamically **provisions fresh AWS infrastructure on every run** using Terraform, then deploys the application to it.

```
📦 Java App  →  🐳 Docker Image  →  ☁️ AWS EC2 (Terraform)  →  🌍 Live App
```

**Key highlights:**
- 🔄 Fully automated pipeline from code commit to production deployment
- 🏗️ Infrastructure is code — reproducible, versioned, and disposable
- 🔐 Secure credential management through Jenkins Credentials Store
- 📦 Docker-based deployment for portability and consistency
- 🗂️ Remote Terraform state stored in AWS S3 for team collaboration

---

## 🏛️ Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                        DEVELOPER WORKFLOW                           │
│                                                                     │
│   💻 Local Code  ──git push──►  📁 Git Repository                  │
│                                        │                            │
│                                        ▼                            │
│                               🤖 Jenkins Server                    │
│                               (159.203.96.230)                      │
│                                        │                            │
│              ┌─────────────────────────┼─────────────────────┐      │
│              ▼                         ▼                      ▼      │
│       🔨 Build JAR           🐳 Build & Push           🌍 Terraform  │
│       (Maven)                (Docker Hub)              (AWS Infra)   │
│                                                               │      │
│                                                               ▼      │
│                              ┌────────────────────────────────┐     │
│                              │       AWS Cloud (us-east-1)    │     │
│                              │                                │     │
│                              │  ┌──────────────────────────┐  │     │
│                              │  │  VPC: 10.0.0.0/16        │  │     │
│                              │  │  ┌────────────────────┐  │  │     │
│                              │  │  │ Subnet: 10.0.10.0/24│  │  │     │
│                              │  │  │  ┌──────────────┐  │  │  │     │
│                              │  │  │  │  EC2 t2.micro │  │  │  │     │
│                              │  │  │  │  Amazon Linux │  │  │  │     │
│                              │  │  │  │  Docker +     │  │  │  │     │
│                              │  │  │  │  Compose      │  │  │  │     │
│                              │  │  │  │  Port: 8080 🌐│  │  │  │     │
│                              │  │  │  └──────────────┘  │  │  │     │
│                              │  │  └────────────────────┘  │  │     │
│                              │  │  Internet Gateway         │  │     │
│                              │  └──────────────────────────┘  │     │
│                              │  📦 S3: Terraform State         │     │
│                              └────────────────────────────────┘     │
└─────────────────────────────────────────────────────────────────────┘
```

---

## 📁 Project Structure

```
4-cicd-terraform/
│
├── 🔧 Jenkinsfile                  # CI/CD pipeline definition (declarative)
├── 📄 pom.xml                      # Maven project config (Spring Boot 2.3.4)
├── 🐳 Dockerfile                   # Container image definition (Corretto JRE 8)
├── 🐙 docker-compose.yaml          # Multi-service orchestration (App + Postgres)
├── 📜 server-cmds.sh               # Deployment script executed on EC2
├── 🚫 .gitignore                   # Git exclusions
│
├── 📂 src/
│   └── main/
│       ├── java/com/example/
│       │   └── Application.java    # Spring Boot entry point
│       └── resources/static/
│           └── index.html          # Web landing page
│
└── 📂 terraform/
    ├── main.tf                     # AWS resource definitions
    ├── variables.tf                # Input variable declarations & defaults
    ├── entry-script.sh             # EC2 user-data: installs Docker & Compose
    └── .terraform.lock.hcl        # Provider version lock (AWS v5.21.0)
```

---

## 🔄 Pipeline Flow

The Jenkins pipeline is defined in [Jenkinsfile](Jenkinsfile) and runs through **4 sequential stages**:

```
┌──────────────────────────────────────────────────────────────────┐
│                    JENKINS PIPELINE STAGES                       │
│                                                                  │
│  ┌──────────────┐   ┌────────────────┐   ┌──────────────────┐   │
│  │  1️⃣  BUILD    │   │  2️⃣  BUILD &   │   │  3️⃣  PROVISION   │   │
│  │     APP      │──►│   PUSH IMAGE   │──►│     SERVER       │   │
│  │              │   │                │   │   (Terraform)    │   │
│  │ mvn package  │   │ docker build   │   │ terraform init   │   │
│  │ → JAR file   │   │ docker push    │   │ terraform apply  │   │
│  │              │   │ Docker Hub ⬆️  │   │ → EC2 IP output  │   │
│  └──────────────┘   └────────────────┘   └──────────────────┘   │
│                                                    │             │
│                                                    ▼             │
│                           ┌────────────────────────────────┐    │
│                           │         4️⃣  DEPLOY              │    │
│                           │                                │    │
│                           │  • Wait 75s (EC2 init)         │    │
│                           │  • SCP: server-cmds.sh         │    │
│                           │  • SCP: docker-compose.yaml    │    │
│                           │  • SSH: docker-compose up      │    │
│                           │  • App live on port 8080 🎉    │    │
│                           └────────────────────────────────┘    │
└──────────────────────────────────────────────────────────────────┘
```

### Stage Details

| Stage | What Happens | Tools Used |
|-------|-------------|------------|
| **1 - Build App** | Compiles Java source and packages into a JAR artifact | Maven 3.9, Jenkins Shared Library |
| **2 - Build Image** | Builds Docker image from Dockerfile, authenticates to Docker Hub, pushes `wbennett/java-maven-app` | Docker, Docker Hub |
| **3 - Provision Server** | Validates AWS credentials, runs `terraform init` + `terraform apply`, captures EC2 public IP | Terraform, AWS CLI, S3 backend |
| **4 - Deploy** | SCPs deployment files to EC2, SSHs in and runs `docker-compose up --detach` | SSH Agent, SCP, Docker Compose |

---

## ☁️ AWS Infrastructure

Provisioned automatically by Terraform in [terraform/main.tf](terraform/main.tf):

```
☁️  AWS us-east-1
│
├── 🌐 VPC  (10.0.0.0/16)
│   ├── 📡 Internet Gateway
│   ├── 🗺️  Route Table  (0.0.0.0/0 → IGW)
│   └── 🔲 Subnet  (10.0.10.0/24, us-east-1a)
│       ├── 🛡️  Security Group
│       │    ├── INBOUND  :22   ← your_ip + jenkins_ip only
│       │    ├── INBOUND  :8080 ← 0.0.0.0/0 (public)
│       │    └── OUTBOUND :ALL  → 0.0.0.0/0
│       └── 🖥️  EC2 Instance  (t2.micro, Amazon Linux 2)
│            ├── Auto-fetches latest AMI (x86_64-gp2)
│            ├── Key Pair: my-new-key-pair-v12
│            ├── User Data: entry-script.sh
│            │    ├── yum update + install docker
│            │    ├── systemctl start docker
│            │    ├── usermod -aG docker ec2-user
│            │    └── install docker-compose v2.20.3
│            └── OUTPUT → ec2_public_ip  (captured by Jenkins)
│
└── 📦 S3 Bucket  (myapp-tf-s3-bucket-wjb)
     └── terraform.tfstate  (remote state backend)
```

### Terraform Remote State

State is stored remotely in S3 to enable team collaboration and prevent state drift:

```hcl
backend "s3" {
  bucket = "myapp-tf-s3-bucket-wjb"
  key    = "myapp/terraform.tfstate"
  region = "us-east-1"
}
```

---

## 🛠️ Technologies Used

| Category | Technology | Version / Notes |
|----------|------------|-----------------|
| **Language** | Java | 1.8 (target) |
| **Framework** | Spring Boot | 2.3.4.RELEASE |
| **Build Tool** | Maven | 3.9 |
| **Containerization** | Docker | Amazon Corretto JRE 8 base |
| **Orchestration** | Docker Compose | v2.20.3 |
| **CI/CD** | Jenkins | Declarative Pipeline |
| **Shared Library** | Jenkins Shared Library | GitLab hosted |
| **IaC** | Terraform | AWS Provider v5.21.0 |
| **Cloud** | AWS EC2 | t2.micro, Amazon Linux 2 |
| **Networking** | AWS VPC | Custom VPC + Subnet + IGW |
| **State Backend** | AWS S3 | Remote Terraform state |
| **Registry** | Docker Hub | `wbennett/java-maven-app` |
| **Database** | PostgreSQL | 16 (docker-compose local) |

---

## ✅ Prerequisites

Before running this pipeline, ensure the following are in place:

### Jenkins Setup
- Jenkins server running and accessible
- Maven tool configured as **`maven-3.9`** in Jenkins Global Tool Configuration
- AWS CLI installed on the Jenkins agent
- Terraform installed on the Jenkins agent
- Jenkins Shared Library configured pointing to the GitLab repository

### Jenkins Credentials (Required)

| Credential ID | Type | Purpose |
|---------------|------|---------|
| `gitlab_credentials` | Username/Password | Access to Jenkins Shared Library on GitLab |
| `jenkins_tf_aws_access_key_id` | Secret Text | AWS Access Key ID for Terraform |
| `jenkins_tf_aws_secret_access_key` | Secret Text | AWS Secret Access Key for Terraform |
| `docker-hub-repo` | Username/Password | Push image to Docker Hub |
| `server-ssh-key` | SSH Private Key | SSH access to provisioned EC2 instance |

### AWS Setup
- IAM user/role with permissions for: EC2, VPC, S3, IAM (key pair read)
- S3 bucket `myapp-tf-s3-bucket-wjb` created in `us-east-1`
- EC2 Key Pair `my-new-key-pair-v12` created in AWS and private key stored in Jenkins

---

## ⚙️ Jenkins Configuration

### Jenkins Shared Library

The pipeline uses a shared library hosted on GitLab for reusable pipeline functions:

```groovy
@Library('jenkins-shared-library@master') _
// Repository: https://gitlab.com/twn-devops-bootcamp/latest/12-terraform/jenkins-shared-library.git
```

**Functions used from shared library:**
- `buildJar()` — runs Maven package
- `buildImage()` — builds Docker image tagged with `$IMAGE_NAME`
- `dockerLogin()` — authenticates to Docker Hub
- `dockerPush()` — pushes image to Docker Hub

### Environment Variables

```groovy
environment {
  IMAGE_NAME      = 'wbennett/java-maven-app'   // Docker Hub image
  TF_VAR_env_prefix = 'test'                     // Terraform env tag prefix
}
```

---

## 📐 Terraform Variables

Defined in [terraform/variables.tf](terraform/variables.tf):

| Variable | Default | Description |
|----------|---------|-------------|
| `vpc_cidr_block` | `10.0.0.0/16` | CIDR range for the VPC |
| `subnet_cidr_block` | `10.0.10.0/24` | CIDR range for the subnet |
| `avail_zone` | `us-east-1a` | Availability zone for subnet and EC2 |
| `env_prefix` | `dev` | Tag prefix for all resources (overridden to `test` by Jenkins) |
| `my_ip` | `108.21.180.83/32` | Your personal IP allowed SSH access |
| `jenkins_ip` | `159.203.96.230/32` | Jenkins server IP allowed SSH access |
| `instance_type` | `t2.micro` | EC2 instance size |
| `region` | `us-east-1` | AWS region for all resources |

> **Note:** `env_prefix` is set to `test` at pipeline runtime via the `TF_VAR_env_prefix` environment variable in the Jenkins `Provision Server` stage.

---

## 💻 Local Development

To run the application locally using Docker Compose:

```bash
# 1. Build the JAR
mvn clean package

# 2. Build the Docker image
docker build -t wbennett/java-maven-app .

# 3. Start all services (app + postgres)
IMAGE=wbennett/java-maven-app docker-compose up -d

# 4. Access the app
open http://localhost:8080
```

**Services started by docker-compose:**

| Service | Image | Port |
|---------|-------|------|
| `java-maven-app` | `wbennett/java-maven-app` | 8080 |
| `postgres` | `postgres:16` | 5432 |

---

## 🔐 Security Notes

| Area | Implementation | Notes |
|------|----------------|-------|
| **AWS Keys** | Jenkins Credentials Store | Never hardcoded in Jenkinsfile |
| **Credential Validation** | Format + length checks in pipeline | Validates AKIA/ASIA prefix, 40-char secret |
| **Whitespace Stripping** | `tr -d '\r\n '` on credentials | Prevents hidden CR/LF from breaking auth |
| **Temporary Credentials** | ASIA prefix + session token support | Works with AWS STS / IAM roles |
| **SSH Keys** | `sshagent` Jenkins plugin | Keys managed by Jenkins, not exposed in env |
| **Docker Password** | `--password-stdin` | Avoids command-line credential exposure |
| **SSH Access** | Restricted to specific IPs | Only `my_ip` and `jenkins_ip` on port 22 |
| **Host Key Checking** | `StrictHostKeyChecking=no` | Convenience trade-off for dynamic IPs |

> ⚠️ **Warning:** `StrictHostKeyChecking=no` is acceptable for ephemeral CI/CD environments with dynamic IPs, but should **not** be used in production persistent environments as it disables MITM protection.

---

## 📊 Deployment Flow Summary

```
👨‍💻 Developer pushes code
        │
        ▼
📁 Git Repo (feature/wjb-jenkinsfile-sshagent)
        │
        ▼ (webhook or manual trigger)
🤖 Jenkins picks up Jenkinsfile
        │
        ├─► 🔨 Stage 1: Build App
        │        └─ mvn clean package → JAR artifact
        │
        ├─► 🐳 Stage 2: Build & Push Image
        │        ├─ docker build -t wbennett/java-maven-app .
        │        ├─ docker login (Docker Hub)
        │        └─ docker push wbennett/java-maven-app
        │
        ├─► 🏗️  Stage 3: Provision Server (Terraform)
        │        ├─ Validate AWS credentials (format + STS check)
        │        ├─ terraform init  (S3 backend)
        │        ├─ terraform apply --auto-approve
        │        └─ Capture EC2_PUBLIC_IP from output
        │
        └─► 🚀 Stage 4: Deploy to EC2
                 ├─ Wait 75s for EC2 boot + Docker install
                 ├─ scp server-cmds.sh → ec2-user@EC2_PUBLIC_IP
                 ├─ scp docker-compose.yaml → ec2-user@EC2_PUBLIC_IP
                 └─ ssh: bash server-cmds.sh IMAGE USER PASS
                          └─ docker-compose up --detach
                               ├─ java-maven-app:8080 ✅
                               └─ postgres:5432 ✅
```

---

*Built as part of DevOps Bootcamp Module 12 — CI/CD with Terraform Infrastructure as Code*
