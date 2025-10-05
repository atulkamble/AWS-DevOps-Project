#!/bin/bash

# AWS DevOps Project - Prerequisites Setup Script
# This script installs and configures all required tools

set -e

echo "🚀 Setting up AWS DevOps Project Prerequisites..."

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if running on macOS or Linux
if [[ "$OSTYPE" == "darwin"* ]]; then
    OS="macos"
    print_status "Detected macOS"
elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
    OS="linux"
    print_status "Detected Linux"
else
    print_error "Unsupported operating system: $OSTYPE"
    exit 1
fi

# Check if Homebrew is installed (macOS)
check_homebrew() {
    if [[ "$OS" == "macos" ]]; then
        if ! command -v brew &> /dev/null; then
            print_status "Installing Homebrew..."
            /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
        else
            print_status "Homebrew already installed"
        fi
    fi
}

# Install AWS CLI
install_aws_cli() {
    if ! command -v aws &> /dev/null; then
        print_status "Installing AWS CLI..."
        if [[ "$OS" == "macos" ]]; then
            curl "https://awscli.amazonaws.com/AWSCLIV2.pkg" -o "AWSCLIV2.pkg"
            sudo installer -pkg AWSCLIV2.pkg -target /
            rm AWSCLIV2.pkg
        else
            curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
            unzip awscliv2.zip
            sudo ./aws/install
            rm -rf aws awscliv2.zip
        fi
    else
        print_status "AWS CLI already installed: $(aws --version)"
    fi
}

# Install Docker
install_docker() {
    if ! command -v docker &> /dev/null; then
        print_status "Installing Docker..."
        if [[ "$OS" == "macos" ]]; then
            brew install --cask docker
            print_warning "Please start Docker Desktop manually"
        else
            # Ubuntu/Debian
            curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
            echo "deb [arch=amd64 signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
            sudo apt-get update
            sudo apt-get install -y docker-ce docker-ce-cli containerd.io
            sudo systemctl start docker
            sudo systemctl enable docker
            sudo usermod -aG docker $USER
            print_warning "Please log out and back in to use Docker without sudo"
        fi
    else
        print_status "Docker already installed: $(docker --version)"
    fi
}

# Install kubectl
install_kubectl() {
    if ! command -v kubectl &> /dev/null; then
        print_status "Installing kubectl..."
        if [[ "$OS" == "macos" ]]; then
            brew install kubectl
        else
            curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
            sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
            rm kubectl
        fi
    else
        print_status "kubectl already installed: $(kubectl version --client --short 2>/dev/null || echo 'kubectl installed')"
    fi
}

# Install Terraform
install_terraform() {
    if ! command -v terraform &> /dev/null; then
        print_status "Installing Terraform..."
        if [[ "$OS" == "macos" ]]; then
            brew tap hashicorp/tap
            brew install hashicorp/tap/terraform
        else
            wget -O- https://apt.releases.hashicorp.com/gpg | gpg --dearmor | sudo tee /usr/share/keyrings/hashicorp-archive-keyring.gpg
            echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
            sudo apt update && sudo apt install terraform
        fi
    else
        print_status "Terraform already installed: $(terraform version | head -1)"
    fi
}

# Install Helm
install_helm() {
    if ! command -v helm &> /dev/null; then
        print_status "Installing Helm..."
        if [[ "$OS" == "macos" ]]; then
            brew install helm
        else
            curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
        fi
    else
        print_status "Helm already installed: $(helm version --short)"
    fi
}

# Install Node.js
install_nodejs() {
    if ! command -v node &> /dev/null; then
        print_status "Installing Node.js..."
        if [[ "$OS" == "macos" ]]; then
            brew install node@18
        else
            curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
            sudo apt-get install -y nodejs
        fi
    else
        print_status "Node.js already installed: $(node --version)"
    fi
}

# Install jq
install_jq() {
    if ! command -v jq &> /dev/null; then
        print_status "Installing jq..."
        if [[ "$OS" == "macos" ]]; then
            brew install jq
        else
            sudo apt-get install -y jq
        fi
    else
        print_status "jq already installed: $(jq --version)"
    fi
}

# Configure AWS CLI
configure_aws() {
    if ! aws sts get-caller-identity &> /dev/null; then
        print_warning "AWS CLI not configured. Please run 'aws configure' to set up your credentials."
        print_status "You'll need:"
        echo "  - AWS Access Key ID"
        echo "  - AWS Secret Access Key"
        echo "  - Default region (e.g., us-west-2)"
        echo "  - Default output format (json)"
    else
        print_status "AWS CLI already configured for: $(aws sts get-caller-identity --query 'Arn' --output text)"
    fi
}

# Create project directories
create_directories() {
    print_status "Creating project directories..."
    mkdir -p logs
    mkdir -p app/logs
    mkdir -p terraform/.terraform
    mkdir -p k8s/environments
    mkdir -p scripts/backup
    mkdir -p monitoring/prometheus
    mkdir -p monitoring/grafana
}

# Main execution
main() {
    print_status "Starting prerequisites installation..."
    
    if [[ "$OS" == "macos" ]]; then
        check_homebrew
    fi
    
    install_aws_cli
    install_docker
    install_kubectl
    install_terraform
    install_helm
    install_nodejs
    install_jq
    create_directories
    configure_aws
    
    print_status "✅ Prerequisites setup completed!"
    print_status "Next steps:"
    echo "  1. Configure AWS CLI if not done: aws configure"
    echo "  2. Verify Docker is running: docker ps"
    echo "  3. Run infrastructure deployment: ./scripts/deploy-infrastructure.sh"
    echo "  4. Deploy the application: ./scripts/deploy-application.sh"
}

# Run main function
main "$@"