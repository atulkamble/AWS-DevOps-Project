# Setup Guide

This guide will walk you through setting up the AWS DevOps project from scratch.

## Prerequisites

Before you begin, ensure you have:

1. **AWS Account** with appropriate permissions
2. **macOS or Linux** system
3. **Git** installed
4. **Terminal/Shell** access

## Step 1: Install Prerequisites

Run the prerequisites setup script:

```bash
./scripts/setup-prerequisites.sh
```

This script will install:
- AWS CLI v2
- Docker
- kubectl
- Terraform
- Helm
- Node.js 18+
- jq

### Manual Installation (if needed)

If the script fails or you prefer manual installation:

#### AWS CLI
```bash
# macOS
curl "https://awscli.amazonaws.com/AWSCLIV2.pkg" -o "AWSCLIV2.pkg"
sudo installer -pkg AWSCLIV2.pkg -target /

# Linux
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install
```

#### Docker
```bash
# macOS
brew install --cask docker

# Linux (Ubuntu/Debian)
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh
```

#### kubectl
```bash
# macOS
brew install kubectl

# Linux
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
```

#### Terraform
```bash
# macOS
brew tap hashicorp/tap
brew install hashicorp/tap/terraform

# Linux
wget -O- https://apt.releases.hashicorp.com/gpg | gpg --dearmor | sudo tee /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update && sudo apt install terraform
```

## Step 2: Configure AWS CLI

Configure your AWS credentials:

```bash
aws configure
```

You'll need:
- **AWS Access Key ID**
- **AWS Secret Access Key**
- **Default region** (e.g., `us-west-2`)
- **Default output format** (`json`)

### Verify AWS Configuration

```bash
aws sts get-caller-identity
```

## Step 3: Required AWS Permissions

Your AWS user/role needs the following permissions:

### IAM Policies
- `AmazonEKSClusterPolicy`
- `AmazonEKSWorkerNodePolicy`
- `AmazonEKS_CNI_Policy`
- `AmazonEC2ContainerRegistryFullAccess`
- `AmazonVPCFullAccess`
- `IAMFullAccess` (for service roles)

### Custom Policy
Create a custom policy with these permissions:

```json
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Action": [
                "eks:*",
                "ec2:*",
                "iam:*",
                "ecr:*",
                "s3:*",
                "dynamodb:*",
                "logs:*",
                "elasticloadbalancing:*",
                "autoscaling:*"
            ],
            "Resource": "*"
        }
    ]
}
```

## Step 4: Validate Setup

Verify all tools are installed and configured:

```bash
# Check AWS CLI
aws --version
aws sts get-caller-identity

# Check Docker
docker --version
docker ps

# Check kubectl
kubectl version --client

# Check Terraform
terraform version

# Check Helm
helm version

# Check Node.js
node --version
npm --version
```

## Step 5: Clone and Prepare Project

```bash
git clone <your-repo-url>
cd AWS-DevOps-Project
```

## Step 6: Environment Configuration

1. Review and modify configuration in `terraform/variables.tf`
2. Adjust regions, instance types, and scaling parameters as needed
3. Update application configuration in `app/.env.example`

## Common Issues and Solutions

### Issue: Docker not running
**Solution**: Start Docker Desktop on macOS or Docker daemon on Linux
```bash
# macOS: Start Docker Desktop application
# Linux:
sudo systemctl start docker
```

### Issue: AWS CLI not configured
**Solution**: Run `aws configure` with your credentials

### Issue: Insufficient AWS permissions
**Solution**: Check IAM policies and add required permissions

### Issue: Region not supported
**Solution**: Choose a region that supports EKS (e.g., us-west-2, us-east-1)

## Next Steps

Once setup is complete, proceed to:
1. [Deployment Guide](deployment.md) - Deploy the infrastructure and application
2. [Monitoring Guide](monitoring.md) - Set up monitoring and observability

## Support

For issues during setup:
1. Check the troubleshooting section
2. Review AWS CloudFormation/Terraform error messages
3. Verify AWS service limits and quotas
4. Check AWS service health dashboard