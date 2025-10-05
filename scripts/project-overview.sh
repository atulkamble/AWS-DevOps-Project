#!/bin/bash

# AWS DevOps Project - Project Overview Script

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

print_header() {
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BLUE}  $1${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
}

print_section() {
    echo -e "${CYAN}▶ $1${NC}"
}

print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_info() {
    echo -e "${YELLOW}ℹ️  $1${NC}"
}

print_warning() {
    echo -e "${RED}⚠️  $1${NC}"
}

# Show project banner
show_banner() {
    echo -e "${PURPLE}"
    cat << 'EOF'
    ╔═══════════════════════════════════════════════════════════════════════════════╗
    ║                        🚀 AWS DevOps Project 🚀                              ║
    ║                                                                               ║
    ║     Production-Grade AWS DevOps Pipeline with Docker, ECR, and EKS           ║
    ║                                                                               ║
    ╚═══════════════════════════════════════════════════════════════════════════════╝
EOF
    echo -e "${NC}"
}

# Show project structure
show_structure() {
    print_header "📁 PROJECT STRUCTURE"
    
    echo "AWS-DevOps-Project/"
    echo "├── 📱 app/                     # Node.js application source code"
    echo "│   ├── routes/                 # API routes (health, users)"
    echo "│   ├── middleware/             # Express middleware"
    echo "│   ├── utils/                  # Utility functions (logger)"
    echo "│   ├── tests/                  # Jest test suites"
    echo "│   ├── package.json            # Node.js dependencies"
    echo "│   └── server.js               # Main application entry point"
    echo "├── 🐳 docker/                  # Docker configuration"
    echo "│   ├── Dockerfile              # Multi-stage production Dockerfile"
    echo "│   ├── docker-compose.yml      # Local development setup"
    echo "│   └── nginx.conf              # Nginx reverse proxy config"
    echo "├── 🏗️ terraform/               # Infrastructure as Code"
    echo "│   ├── main.tf                 # Provider and backend configuration"
    echo "│   ├── variables.tf            # Input variables"
    echo "│   ├── infrastructure.tf       # VPC, EKS, ECR resources"
    echo "│   ├── addons.tf               # EKS addons (ALB controller, autoscaler)"
    echo "│   ├── ecr.tf                  # ECR lifecycle policies"
    echo "│   └── outputs.tf              # Output values"
    echo "├── ☸️ k8s/                     # Kubernetes manifests"
    echo "│   ├── application.yaml        # Deployment, Service, Ingress, HPA"
    echo "│   └── policies.yaml           # Network policies, RBAC, quotas"
    echo "├── 🔄 .github/workflows/       # CI/CD pipelines"
    echo "│   └── ci-cd.yml               # GitHub Actions workflow"
    echo "├── 📊 monitoring/              # Observability stack"
    echo "│   ├── prometheus.yaml         # Prometheus deployment"
    echo "│   └── prometheus/             # Prometheus configuration"
    echo "├── 🛠️ scripts/                 # Automation scripts"
    echo "│   ├── setup-prerequisites.sh  # Install required tools"
    echo "│   ├── deploy-infrastructure.sh # Deploy AWS infrastructure"
    echo "│   ├── deploy-application.sh   # Build and deploy application"
    echo "│   ├── cleanup.sh              # Clean up all resources"
    echo "│   └── utils.sh                # Utility functions"
    echo "├── 📚 docs/                    # Documentation"
    echo "│   ├── setup.md                # Setup instructions"
    echo "│   ├── deployment.md           # Deployment guide"
    echo "│   └── troubleshooting.md      # Troubleshooting guide"
    echo "├── 📄 README.md                # Main project documentation"
    echo "├── 📜 LICENSE                  # MIT license"
    echo "└── 🙈 .gitignore               # Git ignore patterns"
    echo
}

# Show architecture overview
show_architecture() {
    print_header "🏛️ ARCHITECTURE OVERVIEW"
    
    echo "┌─────────────────────────────────────────────────────────────────────────────────┐"
    echo "│                              AWS CLOUD INFRASTRUCTURE                          │"
    echo "├─────────────────────────────────────────────────────────────────────────────────┤"
    echo "│                                                                                 │"
    echo "│  🌐 Internet Gateway                                                           │"
    echo "│          │                                                                     │"
    echo "│          ▼                                                                     │"
    echo "│  ⚖️ Application Load Balancer (ALB)                                           │"
    echo "│          │                                                                     │"
    echo "│          ▼                                                                     │"
    echo "│  ☸️ EKS Cluster (Kubernetes 1.28)                                             │"
    echo "│     ├── 🔧 Managed Node Groups (t3.medium/large)                              │"
    echo "│     ├── 🚀 Node.js Application Pods (3-20 replicas)                           │"
    echo "│     ├── 📊 Prometheus Monitoring                                               │"
    echo "│     ├── 🔍 Horizontal Pod Autoscaler                                           │"
    echo "│     └── 🔐 Network Policies & RBAC                                             │"
    echo "│                                                                                 │"
    echo "│  🗄️ Amazon ECR (Container Registry)                                            │"
    echo "│     └── 🐳 Docker Images with vulnerability scanning                           │"
    echo "│                                                                                 │"
    echo "│  🌐 VPC (10.0.0.0/16)                                                          │"
    echo "│     ├── 🌍 Public Subnets (10.0.101.0/24, 102, 103)                          │"
    echo "│     ├── 🔒 Private Subnets (10.0.1.0/24, 2, 3)                               │"
    echo "│     ├── 📡 NAT Gateways                                                        │"
    echo "│     └── 🔥 Security Groups                                                     │"
    echo "│                                                                                 │"
    echo "│  ☁️ Supporting Services                                                        │"
    echo "│     ├── 📝 CloudWatch Logs                                                     │"
    echo "│     ├── 🏷️ Parameter Store / Secrets Manager                                  │"
    echo "│     └── 📈 CloudWatch Metrics                                                  │"
    echo "│                                                                                 │"
    echo "└─────────────────────────────────────────────────────────────────────────────────┘"
    echo
}

# Show features
show_features() {
    print_header "⭐ KEY FEATURES"
    
    print_section "🔒 Security & Compliance"
    print_success "IAM roles with least privilege"
    print_success "Pod security contexts and policies"
    print_success "Network policies for micro-segmentation"
    print_success "Container image vulnerability scanning"
    print_success "Secrets management with AWS Secrets Manager"
    echo
    
    print_section "📈 Scalability & Performance"
    print_success "Horizontal Pod Autoscaling (HPA)"
    print_success "Cluster autoscaling for cost optimization"
    print_success "Multi-AZ deployment for high availability"
    print_success "Application Load Balancer for traffic distribution"
    print_success "Resource limits and requests optimization"
    echo
    
    print_section "🔄 CI/CD & DevOps"
    print_success "GitHub Actions for automated CI/CD"
    print_success "Multi-environment deployments (dev/staging/prod)"
    print_success "Automated testing and security scanning"
    print_success "Blue-green and rolling deployment strategies"
    print_success "Infrastructure as Code with Terraform"
    echo
    
    print_section "📊 Monitoring & Observability"
    print_success "Prometheus metrics collection"
    print_success "Grafana dashboards for visualization"
    print_success "Application health checks and probes"
    print_success "Centralized logging with CloudWatch"
    print_success "Custom alerts and notifications"
    echo
    
    print_section "🛠️ Developer Experience"
    print_success "Local development with Docker Compose"
    print_success "Automated setup and deployment scripts"
    print_success "Comprehensive documentation"
    print_success "Utility scripts for common operations"
    print_success "Easy troubleshooting and debugging"
    echo
}

# Show quick start guide
show_quick_start() {
    print_header "🚀 QUICK START GUIDE"
    
    print_section "1️⃣ Prerequisites Setup"
    echo "   ./scripts/setup-prerequisites.sh"
    echo "   # Installs AWS CLI, Docker, kubectl, Terraform, etc."
    echo
    
    print_section "2️⃣ Configure AWS Credentials"
    echo "   aws configure"
    echo "   # Set up AWS Access Key, Secret Key, and Region"
    echo
    
    print_section "3️⃣ Deploy Infrastructure"
    echo "   ./scripts/deploy-infrastructure.sh"
    echo "   # Creates EKS cluster, VPC, ECR repository"
    echo
    
    print_section "4️⃣ Deploy Application"
    echo "   ./scripts/deploy-application.sh"
    echo "   # Builds Docker image, deploys to Kubernetes"
    echo
    
    print_section "5️⃣ Verify Deployment"
    echo "   ./scripts/utils.sh status"
    echo "   ./scripts/utils.sh test"
    echo "   # Check application health and status"
    echo
}

# Show utility commands
show_commands() {
    print_header "🔧 UTILITY COMMANDS"
    
    print_section "📊 Monitoring & Status"
    echo "   ./scripts/utils.sh status        # Show overall system status"
    echo "   ./scripts/utils.sh logs          # View application logs"
    echo "   ./scripts/utils.sh test          # Run health checks"
    echo
    
    print_section "🔧 Application Management"
    echo "   ./scripts/utils.sh scale [N]     # Scale to N replicas (default: 3)"
    echo "   ./scripts/utils.sh restart       # Restart application pods"
    echo "   ./scripts/utils.sh update [TAG]  # Update to new image tag"
    echo
    
    print_section "🐛 Debugging & Development"
    echo "   ./scripts/utils.sh shell         # Get shell access to pod"
    echo "   ./scripts/utils.sh port-forward  # Port forward to localhost"
    echo "   kubectl logs -f deployment/aws-devops-app -n aws-devops-app"
    echo
    
    print_section "💾 Backup & Recovery"
    echo "   ./scripts/utils.sh backup        # Backup current state"
    echo "   ./scripts/cleanup.sh             # Clean up all resources"
    echo
}

# Show cost information
show_costs() {
    print_header "💰 ESTIMATED COSTS"
    
    print_section "🔍 Cost Breakdown (us-west-2)"
    echo "   EKS Cluster:          ~$72/month   (control plane)"
    echo "   EC2 Instances:        ~$45/month   (3 x t3.medium nodes)"
    echo "   Application LB:       ~$22/month   (ALB with rules)"
    echo "   NAT Gateways:         ~$32/month   (3 AZs)"
    echo "   ECR Storage:          ~$1/month    (first 500MB free)"
    echo "   CloudWatch Logs:      ~$3/month    (5GB ingestion)"
    echo "   ─────────────────────────────────"
    echo "   Total Estimated:      ~$175/month"
    echo
    
    print_section "💡 Cost Optimization Tips"
    print_success "Use Spot instances for non-production workloads"
    print_success "Enable cluster autoscaler to scale down during low usage"
    print_success "Use Fargate for development environments"
    print_success "Set up budget alerts in AWS Billing"
    print_success "Review and optimize resource requests/limits"
    echo
}

# Show next steps
show_next_steps() {
    print_header "📋 NEXT STEPS"
    
    print_section "🎯 Production Readiness"
    echo "   1. Set up custom domain and SSL certificates"
    echo "   2. Configure backup and disaster recovery"
    echo "   3. Implement comprehensive monitoring dashboards"
    echo "   4. Set up log aggregation and analysis"
    echo "   5. Configure alerting and notification channels"
    echo
    
    print_section "🔧 Advanced Features"
    echo "   1. Implement service mesh (Istio/Linkerd)"
    echo "   2. Add database integration (RDS/DynamoDB)"
    echo "   3. Set up API Gateway and rate limiting"
    echo "   4. Implement caching with ElastiCache"
    echo "   5. Add distributed tracing"
    echo
    
    print_section "🛡️ Security Enhancements"
    echo "   1. Enable AWS Config for compliance monitoring"
    echo "   2. Implement AWS Security Hub"
    echo "   3. Set up VPC Flow Logs analysis"
    echo "   4. Configure AWS WAF for web protection"
    echo "   5. Implement secret rotation"
    echo
}

# Show support information
show_support() {
    print_header "🆘 SUPPORT & RESOURCES"
    
    print_section "📚 Documentation"
    echo "   docs/setup.md           # Detailed setup instructions"
    echo "   docs/deployment.md      # Comprehensive deployment guide"
    echo "   docs/troubleshooting.md # Common issues and solutions"
    echo
    
    print_section "🌐 External Resources"
    echo "   AWS EKS Documentation:     https://docs.aws.amazon.com/eks/"
    echo "   Kubernetes Documentation: https://kubernetes.io/docs/"
    echo "   Terraform AWS Provider:   https://registry.terraform.io/providers/hashicorp/aws/"
    echo "   Docker Best Practices:    https://docs.docker.com/develop/dev-best-practices/"
    echo
    
    print_section "🤝 Community"
    echo "   AWS Community:         https://aws.amazon.com/developer/community/"
    echo "   Kubernetes Slack:      https://kubernetes.slack.com/"
    echo "   Stack Overflow:        Use tags [aws-eks], [kubernetes], [terraform]"
    echo
}

# Main execution
main() {
    clear
    show_banner
    show_structure
    show_architecture
    show_features
    show_quick_start
    show_commands
    show_costs
    show_next_steps
    show_support
    
    echo -e "${GREEN}"
    echo "🎉 AWS DevOps Project is ready for deployment!"
    echo "   Start with: ./scripts/setup-prerequisites.sh"
    echo -e "${NC}"
}

# Run main function
main "$@"