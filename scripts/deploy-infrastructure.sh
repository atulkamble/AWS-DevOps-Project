#!/bin/bash

# AWS DevOps Project - Infrastructure Deployment Script
# This script deploys the EKS cluster and supporting infrastructure using Terraform

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

print_status() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_header() {
    echo -e "${BLUE}[STEP]${NC} $1"
}

# Configuration
TERRAFORM_DIR="./terraform"
AWS_REGION="us-west-2"
PROJECT_NAME="aws-devops-project"
ENVIRONMENT="production"

# Check prerequisites
check_prerequisites() {
    print_header "Checking prerequisites..."
    
    # Check if AWS CLI is configured
    if ! aws sts get-caller-identity &> /dev/null; then
        print_error "AWS CLI not configured. Please run 'aws configure' first."
        exit 1
    fi
    
    # Check required tools
    for tool in terraform kubectl helm jq; do
        if ! command -v $tool &> /dev/null; then
            print_error "$tool is not installed. Please run ./scripts/setup-prerequisites.sh first."
            exit 1
        fi
    done
    
    print_status "All prerequisites met ✅"
}

# Validate AWS permissions
validate_aws_permissions() {
    print_header "Validating AWS permissions..."
    
    CALLER_IDENTITY=$(aws sts get-caller-identity)
    ACCOUNT_ID=$(echo $CALLER_IDENTITY | jq -r '.Account')
    USER_ARN=$(echo $CALLER_IDENTITY | jq -r '.Arn')
    
    print_status "AWS Account ID: $ACCOUNT_ID"
    print_status "User/Role: $USER_ARN"
    
    # Test basic permissions
    if ! aws ec2 describe-regions --region $AWS_REGION &> /dev/null; then
        print_error "Missing EC2 permissions"
        exit 1
    fi
    
    if ! aws iam list-roles --max-items 1 &> /dev/null; then
        print_error "Missing IAM permissions"
        exit 1
    fi
    
    print_status "AWS permissions validated ✅"
}

# Setup Terraform backend
setup_terraform_backend() {
    print_header "Setting up Terraform backend..."
    
    BUCKET_NAME="${PROJECT_NAME}-terraform-state-${ACCOUNT_ID}"
    TABLE_NAME="${PROJECT_NAME}-terraform-lock"
    
    # Create S3 bucket for state
    if ! aws s3 ls "s3://$BUCKET_NAME" &> /dev/null; then
        print_status "Creating S3 bucket for Terraform state: $BUCKET_NAME"
        aws s3 mb "s3://$BUCKET_NAME" --region $AWS_REGION
        
        # Enable versioning
        aws s3api put-bucket-versioning \
            --bucket $BUCKET_NAME \
            --versioning-configuration Status=Enabled
        
        # Enable encryption
        aws s3api put-bucket-encryption \
            --bucket $BUCKET_NAME \
            --server-side-encryption-configuration '{
                "Rules": [
                    {
                        "ApplyServerSideEncryptionByDefault": {
                            "SSEAlgorithm": "AES256"
                        }
                    }
                ]
            }'
        
        # Block public access
        aws s3api put-public-access-block \
            --bucket $BUCKET_NAME \
            --public-access-block-configuration \
            BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
    else
        print_status "S3 bucket already exists: $BUCKET_NAME"
    fi
    
    # Create DynamoDB table for state locking
    if ! aws dynamodb describe-table --table-name $TABLE_NAME --region $AWS_REGION &> /dev/null; then
        print_status "Creating DynamoDB table for Terraform locking: $TABLE_NAME"
        aws dynamodb create-table \
            --table-name $TABLE_NAME \
            --attribute-definitions AttributeName=LockID,AttributeType=S \
            --key-schema AttributeName=LockID,KeyType=HASH \
            --provisioned-throughput ReadCapacityUnits=5,WriteCapacityUnits=5 \
            --region $AWS_REGION
        
        # Wait for table to be active
        print_status "Waiting for DynamoDB table to be active..."
        aws dynamodb wait table-exists --table-name $TABLE_NAME --region $AWS_REGION
    else
        print_status "DynamoDB table already exists: $TABLE_NAME"
    fi
    
    # Update backend configuration
    sed -i.bak "s/your-terraform-state-bucket/$BUCKET_NAME/g" $TERRAFORM_DIR/main.tf
    sed -i.bak "s/terraform-state-lock/$TABLE_NAME/g" $TERRAFORM_DIR/main.tf
    rm -f $TERRAFORM_DIR/main.tf.bak
    
    print_status "Terraform backend configured ✅"
}

# Create terraform.tfvars
create_tfvars() {
    print_header "Creating terraform.tfvars..."
    
    cat > $TERRAFORM_DIR/terraform.tfvars << EOF
# AWS Configuration
aws_region = "$AWS_REGION"
project_name = "$PROJECT_NAME"
environment = "$ENVIRONMENT"

# EKS Configuration
cluster_name = "${PROJECT_NAME}-eks"
cluster_version = "1.28"

# VPC Configuration
vpc_cidr = "10.0.0.0/16"
availability_zones = ["${AWS_REGION}a", "${AWS_REGION}b", "${AWS_REGION}c"]
private_subnets = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
public_subnets = ["10.0.101.0/24", "10.0.102.0/24", "10.0.103.0/24"]

# Node Group Configuration
node_group_instance_types = ["t3.medium", "t3.large"]
node_group_scaling_config = {
  desired_size = 3
  max_size     = 10
  min_size     = 1
}

# Features
enable_cluster_autoscaler = true
enable_aws_load_balancer_controller = true
enable_monitoring = true

# ECR
ecr_repository_name = "aws-devops-app"

# Tags
tags = {
  Owner = "DevOps Team"
  CostCenter = "Engineering"
  Backup = "Required"
}
EOF
    
    print_status "terraform.tfvars created ✅"
}

# Deploy infrastructure
deploy_infrastructure() {
    print_header "Deploying infrastructure with Terraform..."
    
    cd $TERRAFORM_DIR
    
    # Initialize Terraform
    print_status "Initializing Terraform..."
    terraform init
    
    # Validate configuration
    print_status "Validating Terraform configuration..."
    terraform validate
    
    # Plan deployment
    print_status "Creating Terraform plan..."
    terraform plan -out=tfplan
    
    # Apply deployment
    print_status "Applying Terraform configuration..."
    terraform apply tfplan
    
    cd ..
    
    print_status "Infrastructure deployment completed ✅"
}

# Configure kubectl
configure_kubectl() {
    print_header "Configuring kubectl..."
    
    CLUSTER_NAME=$(terraform -chdir=$TERRAFORM_DIR output -raw cluster_name)
    
    print_status "Updating kubeconfig for cluster: $CLUSTER_NAME"
    aws eks update-kubeconfig --region $AWS_REGION --name $CLUSTER_NAME
    
    # Test connection
    print_status "Testing cluster connection..."
    kubectl cluster-info
    kubectl get nodes
    
    print_status "kubectl configured ✅"
}

# Install cluster addons
install_addons() {
    print_header "Installing cluster addons..."
    
    # Install metrics server
    print_status "Installing metrics server..."
    kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
    
    # Wait for metrics server
    kubectl wait --for=condition=available --timeout=300s deployment/metrics-server -n kube-system
    
    print_status "Cluster addons installed ✅"
}

# Create IAM policy for AWS Load Balancer Controller
create_alb_controller_policy() {
    print_header "Creating IAM policy for AWS Load Balancer Controller..."
    
    if ! aws iam get-policy --policy-arn "arn:aws:iam::$ACCOUNT_ID:policy/AWSLoadBalancerControllerIAMPolicy" &> /dev/null; then
        print_status "Creating AWS Load Balancer Controller IAM policy..."
        
        curl -o iam_policy.json https://raw.githubusercontent.com/kubernetes-sigs/aws-load-balancer-controller/v2.6.2/docs/install/iam_policy.json
        
        aws iam create-policy \
            --policy-name AWSLoadBalancerControllerIAMPolicy \
            --policy-document file://iam_policy.json
        
        rm iam_policy.json
    else
        print_status "AWS Load Balancer Controller IAM policy already exists"
    fi
}

# Display outputs
display_outputs() {
    print_header "Deployment Summary"
    
    cd $TERRAFORM_DIR
    
    echo "==================================="
    echo "Infrastructure Deployment Complete!"
    echo "==================================="
    echo
    echo "Cluster Information:"
    echo "  Name: $(terraform output -raw cluster_name)"
    echo "  Endpoint: $(terraform output -raw cluster_endpoint)"
    echo "  Region: $(terraform output -raw region)"
    echo
    echo "ECR Repository:"
    echo "  URL: $(terraform output -raw ecr_repository_url)"
    echo
    echo "VPC Information:"
    echo "  VPC ID: $(terraform output -raw vpc_id)"
    echo "  CIDR: $(terraform output -raw vpc_cidr_block)"
    echo
    echo "Next Steps:"
    echo "  1. Build and push your application image to ECR"
    echo "  2. Deploy your application: ./scripts/deploy-application.sh"
    echo "  3. Set up monitoring: ./scripts/setup-monitoring.sh"
    echo
    
    cd ..
}

# Main execution
main() {
    print_status "🚀 Starting AWS DevOps infrastructure deployment..."
    
    check_prerequisites
    validate_aws_permissions
    setup_terraform_backend
    create_tfvars
    create_alb_controller_policy
    deploy_infrastructure
    configure_kubectl
    install_addons
    display_outputs
    
    print_status "✅ Infrastructure deployment completed successfully!"
}

# Trap errors
trap 'print_error "Deployment failed at line $LINENO"' ERR

# Run main function
main "$@"