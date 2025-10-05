#!/bin/bash

# AWS DevOps Project - Utility Script
# Various utility functions for managing the project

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

# Show help
show_help() {
    echo "AWS DevOps Project Utility Script"
    echo
    echo "Usage: $0 [COMMAND]"
    echo
    echo "Commands:"
    echo "  status      Show status of all resources"
    echo "  logs        Show application logs"
    echo "  scale       Scale application replicas"
    echo "  restart     Restart application pods"
    echo "  shell       Get shell access to a pod"
    echo "  port-forward Port forward to application"
    echo "  backup      Backup current state"
    echo "  restore     Restore from backup"
    echo "  update      Update application image"
    echo "  test        Run health checks"
    echo "  help        Show this help message"
    echo
}

# Show status of all resources
show_status() {
    print_header "AWS DevOps Project Status"
    
    # AWS Resources
    echo "🔹 AWS Resources:"
    if aws sts get-caller-identity &> /dev/null; then
        ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
        echo "  Account ID: $ACCOUNT_ID"
        echo "  Region: $(aws configure get region)"
        
        # EKS Cluster
        if aws eks list-clusters --query 'clusters[?starts_with(@, `aws-devops`)]' --output text | grep -q aws-devops; then
            CLUSTER_NAME=$(aws eks list-clusters --query 'clusters[?starts_with(@, `aws-devops`)]' --output text)
            CLUSTER_STATUS=$(aws eks describe-cluster --name $CLUSTER_NAME --query 'cluster.status' --output text)
            echo "  EKS Cluster: $CLUSTER_NAME ($CLUSTER_STATUS)"
        else
            echo "  EKS Cluster: Not found"
        fi
        
        # ECR Repository
        if aws ecr describe-repositories --repository-names aws-devops-app &> /dev/null; then
            ECR_URL=$(aws ecr describe-repositories --repository-names aws-devops-app --query 'repositories[0].repositoryUri' --output text)
            IMAGE_COUNT=$(aws ecr list-images --repository-name aws-devops-app --query 'length(imageIds)')
            echo "  ECR Repository: $ECR_URL ($IMAGE_COUNT images)"
        else
            echo "  ECR Repository: Not found"
        fi
    else
        echo "  AWS CLI not configured"
    fi
    
    echo
    
    # Kubernetes Resources
    echo "🔹 Kubernetes Resources:"
    if kubectl cluster-info &> /dev/null; then
        # Cluster info
        echo "  Cluster: $(kubectl config current-context)"
        
        # Nodes
        NODE_COUNT=$(kubectl get nodes --no-headers | wc -l)
        echo "  Nodes: $NODE_COUNT"
        
        # Application namespace
        if kubectl get namespace aws-devops-app &> /dev/null; then
            PODS=$(kubectl get pods -n aws-devops-app --no-headers | wc -l)
            RUNNING_PODS=$(kubectl get pods -n aws-devops-app --field-selector=status.phase=Running --no-headers | wc -l)
            echo "  Application Pods: $RUNNING_PODS/$PODS running"
            
            # Services
            if kubectl get svc -n aws-devops-app aws-devops-app-service &> /dev/null; then
                SERVICE_TYPE=$(kubectl get svc -n aws-devops-app aws-devops-app-service -o jsonpath='{.spec.type}')
                EXTERNAL_IP=$(kubectl get svc -n aws-devops-app aws-devops-app-service -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || echo "Pending")
                echo "  Service: $SERVICE_TYPE ($EXTERNAL_IP)"
            fi
            
            # HPA
            if kubectl get hpa -n aws-devops-app aws-devops-app-hpa &> /dev/null; then
                CURRENT_REPLICAS=$(kubectl get hpa -n aws-devops-app aws-devops-app-hpa -o jsonpath='{.status.currentReplicas}')
                DESIRED_REPLICAS=$(kubectl get hpa -n aws-devops-app aws-devops-app-hpa -o jsonpath='{.status.desiredReplicas}')
                echo "  HPA: $CURRENT_REPLICAS/$DESIRED_REPLICAS replicas"
            fi
        else
            echo "  Application: Not deployed"
        fi
        
        # Monitoring
        if kubectl get namespace monitoring &> /dev/null; then
            MONITORING_PODS=$(kubectl get pods -n monitoring --field-selector=status.phase=Running --no-headers | wc -l)
            echo "  Monitoring: $MONITORING_PODS pods running"
        else
            echo "  Monitoring: Not deployed"
        fi
    else
        echo "  kubectl not configured"
    fi
    
    echo
}

# Show application logs
show_logs() {
    print_header "Application Logs"
    
    if kubectl get deployment aws-devops-app -n aws-devops-app &> /dev/null; then
        kubectl logs -f deployment/aws-devops-app -n aws-devops-app --tail=100
    else
        print_error "Application not deployed"
        exit 1
    fi
}

# Scale application
scale_app() {
    local replicas=${1:-3}
    
    print_header "Scaling application to $replicas replicas"
    
    if kubectl get deployment aws-devops-app -n aws-devops-app &> /dev/null; then
        kubectl scale deployment aws-devops-app --replicas=$replicas -n aws-devops-app
        kubectl rollout status deployment/aws-devops-app -n aws-devops-app
        print_status "Application scaled to $replicas replicas ✅"
    else
        print_error "Application not deployed"
        exit 1
    fi
}

# Restart application
restart_app() {
    print_header "Restarting application"
    
    if kubectl get deployment aws-devops-app -n aws-devops-app &> /dev/null; then
        kubectl rollout restart deployment/aws-devops-app -n aws-devops-app
        kubectl rollout status deployment/aws-devops-app -n aws-devops-app
        print_status "Application restarted ✅"
    else
        print_error "Application not deployed"
        exit 1
    fi
}

# Get shell access
get_shell() {
    print_header "Getting shell access to application pod"
    
    if kubectl get pods -n aws-devops-app -l app=aws-devops-app | grep -q Running; then
        POD_NAME=$(kubectl get pods -n aws-devops-app -l app=aws-devops-app -o jsonpath='{.items[0].metadata.name}')
        print_status "Connecting to pod: $POD_NAME"
        kubectl exec -it $POD_NAME -n aws-devops-app -- /bin/sh
    else
        print_error "No running application pods found"
        exit 1
    fi
}

# Port forward
port_forward() {
    local local_port=${1:-8080}
    
    print_header "Port forwarding to application (localhost:$local_port)"
    
    if kubectl get svc aws-devops-app-service -n aws-devops-app &> /dev/null; then
        print_status "Forwarding localhost:$local_port -> aws-devops-app-service:80"
        print_status "Press Ctrl+C to stop"
        kubectl port-forward svc/aws-devops-app-service $local_port:80 -n aws-devops-app
    else
        print_error "Application service not found"
        exit 1
    fi
}

# Backup current state
backup_state() {
    print_header "Backing up current state"
    
    BACKUP_DIR="./backups/$(date +%Y%m%d_%H%M%S)"
    mkdir -p $BACKUP_DIR
    
    # Backup Kubernetes resources
    if kubectl cluster-info &> /dev/null; then
        print_status "Backing up Kubernetes resources..."
        kubectl get all -n aws-devops-app -o yaml > $BACKUP_DIR/k8s-resources.yaml
        kubectl get configmaps,secrets -n aws-devops-app -o yaml > $BACKUP_DIR/k8s-configs.yaml
    fi
    
    # Backup Terraform state
    if [ -f "./terraform/terraform.tfstate" ]; then
        print_status "Backing up Terraform state..."
        cp ./terraform/terraform.tfstate $BACKUP_DIR/
        cp ./terraform/terraform.tfvars $BACKUP_DIR/ 2>/dev/null || true
    fi
    
    # Create backup info
    cat > $BACKUP_DIR/backup-info.txt << EOF
Backup created: $(date)
AWS Account: $(aws sts get-caller-identity --query Account --output text 2>/dev/null || echo "N/A")
Cluster: $(kubectl config current-context 2>/dev/null || echo "N/A")
Git commit: $(git rev-parse HEAD 2>/dev/null || echo "N/A")
EOF
    
    print_status "Backup created: $BACKUP_DIR ✅"
}

# Update application image
update_image() {
    local image_tag=${1:-latest}
    
    print_header "Updating application image to tag: $image_tag"
    
    if kubectl get deployment aws-devops-app -n aws-devops-app &> /dev/null; then
        ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
        AWS_REGION=$(aws configure get region)
        NEW_IMAGE="$ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/aws-devops-app:$image_tag"
        
        kubectl set image deployment/aws-devops-app aws-devops-app=$NEW_IMAGE -n aws-devops-app
        kubectl rollout status deployment/aws-devops-app -n aws-devops-app
        
        print_status "Application updated to $NEW_IMAGE ✅"
    else
        print_error "Application not deployed"
        exit 1
    fi
}

# Run health checks
run_tests() {
    print_header "Running health checks"
    
    # Test cluster connectivity
    if kubectl cluster-info &> /dev/null; then
        print_status "✅ Kubernetes cluster accessible"
    else
        print_error "❌ Kubernetes cluster not accessible"
        return 1
    fi
    
    # Test application health
    if kubectl get pods -n aws-devops-app -l app=aws-devops-app | grep -q Running; then
        print_status "✅ Application pods running"
        
        # Test health endpoint
        if kubectl get svc aws-devops-app-service -n aws-devops-app &> /dev/null; then
            print_status "Testing health endpoint..."
            kubectl run test-pod --rm -i --restart=Never --image=curlimages/curl -- curl -f aws-devops-app-service.aws-devops-app.svc.cluster.local/health
            print_status "✅ Health endpoint responding"
        fi
    else
        print_error "❌ Application pods not running"
    fi
    
    # Test monitoring
    if kubectl get pods -n monitoring | grep -q Running; then
        print_status "✅ Monitoring stack running"
    else
        print_warning "⚠️ Monitoring stack not running"
    fi
    
    print_status "Health checks completed ✅"
}

# Main execution
main() {
    case "${1:-help}" in
        status)
            show_status
            ;;
        logs)
            show_logs
            ;;
        scale)
            scale_app $2
            ;;
        restart)
            restart_app
            ;;
        shell)
            get_shell
            ;;
        port-forward)
            port_forward $2
            ;;
        backup)
            backup_state
            ;;
        update)
            update_image $2
            ;;
        test)
            run_tests
            ;;
        help|*)
            show_help
            ;;
    esac
}

# Run main function
main "$@"