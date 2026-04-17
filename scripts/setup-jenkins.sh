#!/usr/bin/env bash
# ============================================================
# setup-jenkins.sh — Install and configure Jenkins on Ubuntu
# ============================================================
set -euo pipefail

echo "==> Installing Jenkins dependencies..."
sudo apt-get update -qq
sudo apt-get install -y fontconfig openjdk-17-jre curl gnupg

echo "==> Adding Jenkins repository..."
curl -fsSL https://pkg.jenkins.io/debian-stable/jenkins.io-2023.key | sudo tee /usr/share/keyrings/jenkins-keyring.asc > /dev/null
echo "deb [signed-by=/usr/share/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" | sudo tee /etc/apt/sources.list.d/jenkins.list > /dev/null

echo "==> Installing Jenkins..."
sudo apt-get update -qq
sudo apt-get install -y jenkins

echo "==> Installing Docker..."
sudo apt-get install -y docker.io
sudo usermod -aG docker jenkins
sudo systemctl enable docker

echo "==> Installing kubectl..."
curl -fsSL -o /tmp/kubectl "https://dl.k8s.io/release/$(curl -fsSL https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 /tmp/kubectl /usr/local/bin/kubectl
rm /tmp/kubectl

echo "==> Installing AWS CLI v2..."
curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o /tmp/awscliv2.zip
unzip -qo /tmp/awscliv2.zip -d /tmp
sudo /tmp/aws/install --update
rm -rf /tmp/awscliv2.zip /tmp/aws

echo "==> Installing Trivy..."
sudo apt-get install -y wget apt-transport-https
wget -qO - https://aquasecurity.github.io/trivy-repo/deb/public.key | gpg --dearmor | sudo tee /usr/share/keyrings/trivy.gpg > /dev/null
echo "deb [signed-by=/usr/share/keyrings/trivy.gpg] https://aquasecurity.github.io/trivy-repo/deb generic main" | sudo tee /etc/apt/sources.list.d/trivy.list
sudo apt-get update -qq
sudo apt-get install -y trivy

echo "==> Starting Jenkins..."
sudo systemctl enable jenkins
sudo systemctl start jenkins

echo ""
echo "========================================="
echo "Jenkins is running at http://localhost:8080"
echo "Initial admin password:"
sudo cat /var/lib/jenkins/secrets/initialAdminPassword
echo ""
echo "========================================="
echo "Install recommended plugins, then add:"
echo "  - Docker Pipeline"
echo "  - AWS Credentials"
echo "  - Kubernetes CLI"
echo "  - Slack Notification"
echo "========================================="
