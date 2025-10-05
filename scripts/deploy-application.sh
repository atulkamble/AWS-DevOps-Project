#!/bin/bash

# AWS DevOps Project - Application Deployment Script
# This script builds and deploys the application to EKS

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
APP_DIR="./app"
K8S_DIR="./k8s"
AWS_REGION="us-west-2"
ECR_REPOSITORY="aws-devops-app"
NAMESPACE="aws-devops-app"

# Get AWS Account ID
get_account_id() {
    AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
    export AWS_ACCOUNT_ID
}

# Check prerequisites
check_prerequisites() {
    print_header "Checking prerequisites..."
    
    # Check if infrastructure is deployed
    if ! terraform -chdir=$TERRAFORM_DIR show &> /dev/null; then
        print_error "Infrastructure not deployed. Please run ./scripts/deploy-infrastructure.sh first."
        exit 1
    fi
    
    # Check required tools
    for tool in docker kubectl aws jq; do
        if ! command -v $tool &> /dev/null; then
            print_error "$tool is not installed. Please run ./scripts/setup-prerequisites.sh first."
            exit 1
        fi
    done
    
    # Check Docker is running
    if ! docker ps &> /dev/null; then
        print_error "Docker is not running. Please start Docker."
        exit 1
    fi
    
    # Check kubectl access
    if ! kubectl cluster-info &> /dev/null; then
        print_error "kubectl not configured for EKS cluster. Please run ./scripts/deploy-infrastructure.sh first."
        exit 1
    fi
    
    print_status "All prerequisites met ✅"
}

# Login to ECR
login_to_ecr() {
    print_header "Logging into Amazon ECR..."
    
    aws ecr get-login-password --region $AWS_REGION | docker login --username AWS --password-stdin $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com
    
    print_status "ECR login successful ✅"
}

# Build and push Docker image
build_and_push_image() {
    print_header "Building and pushing Docker image..."
    
    # Get ECR repository URL from Terraform output
    ECR_URL=$(terraform -chdir=$TERRAFORM_DIR output -raw ecr_repository_url)
    
    # Generate image tag
    GIT_COMMIT=$(git rev-parse --short HEAD 2>/dev/null || echo "latest")
    IMAGE_TAG="v$(date +%Y%m%d)-${GIT_COMMIT}"
    
    # Build image
    print_status "Building Docker image..."
    docker build -f docker/Dockerfile -t $ECR_REPOSITORY:$IMAGE_TAG --target production $APP_DIR
    
    # Tag for ECR
    docker tag $ECR_REPOSITORY:$IMAGE_TAG $ECR_URL:$IMAGE_TAG
    docker tag $ECR_REPOSITORY:$IMAGE_TAG $ECR_URL:latest
    
    # Push to ECR
    print_status "Pushing image to ECR..."
    docker push $ECR_URL:$IMAGE_TAG
    docker push $ECR_URL:latest
    
    # Export for use in deployment
    export IMAGE_URI="$ECR_URL:$IMAGE_TAG"
    export IMAGE_TAG
    
    print_status "Image pushed: $ECR_URL:$IMAGE_TAG ✅"
}

# Update Kubernetes manifests
update_k8s_manifests() {
    print_header "Updating Kubernetes manifests..."
    
    # Create temporary directory for manifests
    TEMP_K8S_DIR="/tmp/k8s-deploy"
    rm -rf $TEMP_K8S_DIR
    cp -r $K8S_DIR $TEMP_K8S_DIR
    
    # Replace placeholders in manifests
    find $TEMP_K8S_DIR -name "*.yaml" -exec sed -i.bak \
        -e "s|AWS_ACCOUNT_ID|$AWS_ACCOUNT_ID|g" \
        -e "s|AWS_REGION|$AWS_REGION|g" \
        -e "s|aws-devops-app:latest|$ECR_REPOSITORY:$IMAGE_TAG|g" {} \;
    
    # Remove backup files
    find $TEMP_K8S_DIR -name "*.bak" -delete
    
    export TEMP_K8S_DIR
    print_status "Kubernetes manifests updated ✅"
}

# Create namespace and secrets
create_namespace_and_secrets() {
    print_header "Creating namespace and secrets..."
    
    # Create namespace
    kubectl create namespace $NAMESPACE --dry-run=client -o yaml | kubectl apply -f -
    
    # Create image pull secret for ECR
    kubectl create secret docker-registry ecr-secret \
        --docker-server=$AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com \
        --docker-username=AWS \
        --docker-password=$(aws ecr get-login-password --region $AWS_REGION) \
        --namespace=$NAMESPACE \
        --dry-run=client -o yaml | kubectl apply -f -
    
    # Patch service account to use image pull secret
    kubectl patch serviceaccount default -n $NAMESPACE -p '{"imagePullSecrets": [{"name": "ecr-secret"}]}'
    
    print_status "Namespace and secrets created ✅"
}

# Deploy application
deploy_application() {
    print_header "Deploying application to Kubernetes..."
    
    # Apply policies first
    kubectl apply -f $TEMP_K8S_DIR/policies.yaml
    
    # Apply application manifests
    kubectl apply -f $TEMP_K8S_DIR/application.yaml
    
    # Wait for deployment to be ready
    print_status "Waiting for deployment to be ready..."
    kubectl rollout status deployment/aws-devops-app -n $NAMESPACE --timeout=600s
    
    print_status "Application deployed ✅"
}

# Verify deployment
verify_deployment() {
    print_header "Verifying deployment..."
    
    # Check pods
    print_status "Pod status:"
    kubectl get pods -n $NAMESPACE -l app=aws-devops-app
    
    # Check services
    print_status "Service status:"
    kubectl get svc -n $NAMESPACE
    
    # Check ingress
    print_status "Ingress status:"
    kubectl get ingress -n $NAMESPACE
    
    # Get service endpoint
    print_status "Getting service endpoint..."
    sleep 30  # Wait for load balancer to be ready
    
    EXTERNAL_IP=$(kubectl get svc aws-devops-app-service -n $NAMESPACE -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || echo "")
    
    if [ -n "$EXTERNAL_IP" ]; then
        print_status "Service endpoint: http://$EXTERNAL_IP"
        
        # Test health endpoint
        print_status "Testing health endpoint..."
        for i in {1..5}; do
            if curl -f -s "http://$EXTERNAL_IP/health" > /dev/null; then
                print_status "Health check passed ✅"
                break
            else
                print_warning "Health check attempt $i failed, retrying in 30s..."
                sleep 30
            fi
        done
    else
        print_warning "Service endpoint not yet available. Check service status with: kubectl get svc -n $NAMESPACE"
    fi
}

# Setup monitoring
setup_monitoring() {
    print_header "Setting up basic monitoring..."
    
    # Create monitoring namespace
    kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -
    
    # Apply monitoring components (if available)
    if [ -d "./monitoring" ]; then
        kubectl apply -f ./monitoring/ -n monitoring
        print_status "Monitoring components applied ✅"
    else
        print_warning "Monitoring directory not found, skipping monitoring setup"
    fi
}

# Display deployment information
display_deployment_info() {
    print_header "Deployment Summary"
    
    echo "================================="
    echo "Application Deployment Complete!"
    echo "================================="
    echo
    echo "Application Information:"
    echo "  Name: aws-devops-app"
    echo "  Namespace: $NAMESPACE"
    echo "  Image: $IMAGE_URI"
    echo "  Tag: $IMAGE_TAG"
    echo
    echo "Kubernetes Resources:"
    echo "  Deployment: $(kubectl get deployment aws-devops-app -n $NAMESPACE -o jsonpath='{.status.replicas}')/$(kubectl get deployment aws-devops-app -n $NAMESPACE -o jsonpath='{.status.readyReplicas}') pods ready"
    echo "  Service: $(kubectl get svc aws-devops-app-service -n $NAMESPACE -o jsonpath='{.spec.type}')"
    echo "  HPA: $(kubectl get hpa aws-devops-app-hpa -n $NAMESPACE -o jsonpath='{.status.currentReplicas}')/$(kubectl get hpa aws-devops-app-hpa -n $NAMESPACE -o jsonpath='{.spec.maxReplicas}') replicas"
    echo
    
    # Get external endpoint
    EXTERNAL_IP=$(kubectl get svc aws-devops-app-service -n $NAMESPACE -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || echo "Not available yet")
    echo "External Endpoint: http://$EXTERNAL_IP"
    echo
    echo "Useful Commands:"
    echo "  Check pods: kubectl get pods -n $NAMESPACE"
    echo "  Check logs: kubectl logs -f deployment/aws-devops-app -n $NAMESPACE"
    echo "  Check service: kubectl get svc -n $NAMESPACE"
    echo "  Port forward: kubectl port-forward svc/aws-devops-app-service 8080:80 -n $NAMESPACE"
    echo
    echo "Health Endpoints:"
    echo "  Health: http://$EXTERNAL_IP/health"
    echo "  Ready: http://$EXTERNAL_IP/health/ready"
    echo "  Live: http://$EXTERNAL_IP/health/live"
    echo "  API: http://$EXTERNAL_IP/api/v1/users"
    echo
}

# Cleanup function
cleanup() {
    if [ -n "$TEMP_K8S_DIR" ] && [ -d "$TEMP_K8S_DIR" ]; then
        rm -rf $TEMP_K8S_DIR
    fi
}

# Main execution
main() {
    print_status "🚀 Starting application deployment..."
    
    get_account_id
    check_prerequisites
    login_to_ecr
    build_and_push_image
    update_k8s_manifests
    create_namespace_and_secrets
    deploy_application
    verify_deployment
    setup_monitoring
    display_deployment_info
    
    print_status "✅ Application deployment completed successfully!"
}

# Trap errors and cleanup
trap 'print_error "Deployment failed at line $LINENO"; cleanup' ERR
trap cleanup EXIT

# Run main function
main "$@"