#!/bin/bash

# AWS DevOps Project - Cleanup Script
# This script safely removes all deployed resources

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
NAMESPACE="aws-devops-app"
MONITORING_NAMESPACE="monitoring"

# Confirmation prompt
confirm_cleanup() {
    print_warning "This will delete ALL resources including:"
    echo "  - EKS Cluster and nodes"
    echo "  - VPC and networking components"
    echo "  - ECR repository and images"
    echo "  - Load balancers and security groups"
    echo "  - Application deployments"
    echo "  - Monitoring stack"
    echo
    read -p "Are you sure you want to proceed? (type 'yes' to confirm): " confirmation
    
    if [ "$confirmation" != "yes" ]; then
        print_status "Cleanup cancelled."
        exit 0
    fi
}

# Delete Kubernetes resources
cleanup_kubernetes() {
    print_header "Cleaning up Kubernetes resources..."
    
    if kubectl cluster-info &> /dev/null; then
        # Delete application namespace
        if kubectl get namespace $NAMESPACE &> /dev/null; then
            print_status "Deleting application namespace: $NAMESPACE"
            kubectl delete namespace $NAMESPACE --timeout=300s || true
        fi
        
        # Delete monitoring namespace
        if kubectl get namespace $MONITORING_NAMESPACE &> /dev/null; then
            print_status "Deleting monitoring namespace: $MONITORING_NAMESPACE"
            kubectl delete namespace $MONITORING_NAMESPACE --timeout=300s || true
        fi
        
        # Delete cluster-wide resources
        print_status "Cleaning up cluster-wide resources..."
        kubectl delete clusterrolebinding prometheus 2>/dev/null || true
        kubectl delete clusterrole prometheus 2>/dev/null || true
        
        print_status "Kubernetes resources cleaned up ✅"
    else
        print_warning "kubectl not configured or cluster not accessible"
    fi
}

# Delete ECR images
cleanup_ecr_images() {
    print_header "Cleaning up ECR images..."
    
    if aws ecr describe-repositories --repository-names aws-devops-app &> /dev/null; then
        print_status "Deleting ECR images..."
        
        # Get all image tags
        IMAGE_TAGS=$(aws ecr list-images --repository-name aws-devops-app --query 'imageIds[].imageTag' --output text)
        
        if [ -n "$IMAGE_TAGS" ]; then
            # Delete all images
            for tag in $IMAGE_TAGS; do
                aws ecr batch-delete-image --repository-name aws-devops-app --image-ids imageTag=$tag
            done
            print_status "ECR images deleted ✅"
        else
            print_status "No ECR images to delete"
        fi
    else
        print_warning "ECR repository not found or not accessible"
    fi
}

# Destroy infrastructure with Terraform
cleanup_infrastructure() {
    print_header "Destroying infrastructure with Terraform..."
    
    if [ -d "$TERRAFORM_DIR" ] && [ -f "$TERRAFORM_DIR/terraform.tfstate" ]; then
        cd $TERRAFORM_DIR
        
        print_status "Planning destruction..."
        terraform plan -destroy
        
        print_status "Destroying infrastructure..."
        terraform destroy -auto-approve
        
        cd ..
        print_status "Infrastructure destroyed ✅"
    else
        print_warning "Terraform state not found, skipping infrastructure cleanup"
    fi
}

# Cleanup local Docker images
cleanup_docker() {
    print_header "Cleaning up local Docker images..."
    
    if docker images | grep -q aws-devops-app; then
        print_status "Removing local Docker images..."
        docker images | grep aws-devops-app | awk '{print $3}' | xargs docker rmi -f || true
        print_status "Local Docker images cleaned ✅"
    else
        print_status "No local Docker images to clean"
    fi
}

# Cleanup Terraform backend (optional)
cleanup_terraform_backend() {
    print_header "Terraform backend cleanup (optional)..."
    
    read -p "Do you want to delete the Terraform state bucket and DynamoDB table? (y/N): " delete_backend
    
    if [ "$delete_backend" = "y" ] || [ "$delete_backend" = "Y" ]; then
        ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
        BUCKET_NAME="aws-devops-project-terraform-state-${ACCOUNT_ID}"
        TABLE_NAME="aws-devops-project-terraform-lock"
        
        # Delete S3 bucket
        if aws s3 ls "s3://$BUCKET_NAME" &> /dev/null; then
            print_status "Deleting S3 bucket: $BUCKET_NAME"
            aws s3 rm "s3://$BUCKET_NAME" --recursive
            aws s3 rb "s3://$BUCKET_NAME"
        fi
        
        # Delete DynamoDB table
        if aws dynamodb describe-table --table-name $TABLE_NAME &> /dev/null; then
            print_status "Deleting DynamoDB table: $TABLE_NAME"
            aws dynamodb delete-table --table-name $TABLE_NAME
        fi
        
        print_status "Terraform backend cleaned ✅"
    else
        print_status "Terraform backend preserved"
    fi
}

# Cleanup temporary files
cleanup_temp_files() {
    print_header "Cleaning up temporary files..."
    
    # Remove temporary files
    rm -rf /tmp/k8s-deploy
    rm -rf $TERRAFORM_DIR/.terraform
    rm -f $TERRAFORM_DIR/tfplan
    rm -f $TERRAFORM_DIR/terraform.tfvars
    rm -f iam_policy.json
    
    # Remove logs
    rm -rf logs/
    rm -rf app/logs/
    
    print_status "Temporary files cleaned ✅"
}

# Final verification
verify_cleanup() {
    print_header "Verifying cleanup..."
    
    # Check for remaining resources
    print_status "Checking for remaining AWS resources..."
    
    # Check EKS clusters
    CLUSTERS=$(aws eks list-clusters --query 'clusters[?starts_with(@, `aws-devops`)]' --output text)
    if [ -n "$CLUSTERS" ]; then
        print_warning "Found remaining EKS clusters: $CLUSTERS"
    fi
    
    # Check ECR repositories
    REPOS=$(aws ecr describe-repositories --query 'repositories[?repositoryName==`aws-devops-app`].repositoryName' --output text 2>/dev/null || echo "")
    if [ -n "$REPOS" ]; then
        print_warning "Found remaining ECR repositories: $REPOS"
    fi
    
    # Check VPCs
    VPCS=$(aws ec2 describe-vpcs --filters "Name=tag:Project,Values=aws-devops-project" --query 'Vpcs[].VpcId' --output text)
    if [ -n "$VPCS" ]; then
        print_warning "Found remaining VPCs: $VPCS"
    fi
    
    print_status "Cleanup verification completed ✅"
}

# Display summary
display_summary() {
    print_header "Cleanup Summary"
    
    echo "================================"
    echo "Cleanup Operation Complete!"
    echo "================================"
    echo
    echo "Resources cleaned up:"
    echo "  ✅ Kubernetes resources (applications, services)"
    echo "  ✅ ECR repository images"
    echo "  ✅ AWS infrastructure (EKS, VPC, etc.)"
    echo "  ✅ Local Docker images"
    echo "  ✅ Temporary files and logs"
    echo
    echo "If you want to redeploy:"
    echo "  1. Run: ./scripts/deploy-infrastructure.sh"
    echo "  2. Run: ./scripts/deploy-application.sh"
    echo
    print_status "Thank you for using AWS DevOps Project! 🚀"
}

# Main execution
main() {
    print_status "🧹 Starting AWS DevOps Project cleanup..."
    
    confirm_cleanup
    cleanup_kubernetes
    cleanup_ecr_images
    cleanup_infrastructure
    cleanup_docker
    cleanup_terraform_backend
    cleanup_temp_files
    verify_cleanup
    display_summary
    
    print_status "✅ Cleanup completed successfully!"
}

# Trap errors
trap 'print_error "Cleanup failed at line $LINENO"' ERR

# Run main function
main "$@"