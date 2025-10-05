# AWS DevOps Project - Production Grade

This is a complete AWS DevOps project demonstrating modern cloud-native application deployment using Docker, Amazon ECR, and Amazon EKS with CI/CD pipelines.

## 🏗️ Architecture Overview

- **Application**: Node.js REST API with Express
- **Containerization**: Docker
- **Container Registry**: Amazon ECR
- **Orchestration**: Amazon EKS (Kubernetes)
- **CI/CD**: GitHub Actions
- **Infrastructure**: Terraform
- **Monitoring**: CloudWatch, Prometheus, Grafana
- **Security**: IAM roles, RBAC, Security groups

## 📁 Project Structure

```
├── app/                    # Application source code
├── docker/                 # Docker configurations
├── terraform/              # Infrastructure as Code
├── k8s/                    # Kubernetes manifests
├── .github/workflows/      # CI/CD pipelines
├── scripts/                # Automation scripts
├── monitoring/             # Monitoring configurations
└── docs/                   # Documentation
```

## 🚀 Quick Start

### Step 1: Prerequisites
First, ensure you have the following installed:
- AWS CLI v2
- Docker Desktop
- Git

### Step 2: Clone and Setup
```bash
# Clone the repository
git clone <your-repo-url>
cd AWS-DevOps-Project

# Make scripts executable
chmod +x scripts/*.sh

# Run the project overview
./scripts/project-overview.sh

# Install all prerequisites automatically
./scripts/setup-prerequisites.sh
```

### Step 3: Configure AWS
```bash
# Configure AWS credentials
aws configure
# Enter your:
# - AWS Access Key ID
# - AWS Secret Access Key  
# - Default region (e.g., us-west-2)
# - Default output format (json)

# Verify AWS configuration
aws sts get-caller-identity
```

### Step 4: Deploy Infrastructure
```bash
# Deploy the complete AWS infrastructure
./scripts/deploy-infrastructure.sh

# This will create:
# - EKS cluster with managed node groups
# - VPC with public/private subnets
# - ECR repository
# - S3 bucket for Terraform state
# - DynamoDB table for state locking
# - IAM roles and security groups
```

### Step 5: Deploy Application
```bash
# Build and deploy the application
./scripts/deploy-application.sh

# This will:
# - Build Docker image from source
# - Push image to ECR
# - Deploy to Kubernetes
# - Set up monitoring and autoscaling
```

### Step 6: Verify Deployment
```bash
# Check overall system status
./scripts/utils.sh status

# Run health checks
./scripts/utils.sh test

# View application logs
./scripts/utils.sh logs

# Access application locally
./scripts/utils.sh port-forward 8080
# Then visit: http://localhost:8080
```

## 🏃‍♂️ Running the Project

### Local Development
```bash
# Start local development environment
cd app
npm install
npm run dev

# Or using Docker Compose
cd docker
docker-compose up -d

# Access the application
curl http://localhost:3000/health
```

### Production Deployment
```bash
# Full production deployment (one command)
./scripts/setup-prerequisites.sh && \
./scripts/deploy-infrastructure.sh && \
./scripts/deploy-application.sh

# Monitor deployment progress
kubectl get pods -n aws-devops-app -w
```

### Testing the Application
```bash
# Get external endpoint
EXTERNAL_IP=$(kubectl get svc aws-devops-app-service -n aws-devops-app -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')

# Test health endpoint
curl http://$EXTERNAL_IP/health

# Test API endpoints
curl http://$EXTERNAL_IP/api/v1/users
curl -X POST http://$EXTERNAL_IP/api/v1/users \
  -H "Content-Type: application/json" \
  -d '{"name":"John Doe","email":"john@example.com"}'
```

### Scaling the Application
```bash
# Scale to 5 replicas
./scripts/utils.sh scale 5

# Update to new image version
./scripts/utils.sh update v2.0.0

# Restart application pods
./scripts/utils.sh restart
```

### Monitoring and Debugging
```bash
# Access Prometheus metrics
kubectl port-forward svc/prometheus 9090:9090 -n monitoring
# Visit: http://localhost:9090

# Get shell access to application pod
./scripts/utils.sh shell

# Check cluster resources
kubectl top nodes
kubectl top pods -n aws-devops-app
```

### Cleanup
```bash
# Clean up all AWS resources
./scripts/cleanup.sh

# This will remove:
# - Application deployments
# - EKS cluster and nodes
# - VPC and networking
# - ECR repository and images
# - Load balancers and security groups
```

## 📋 System Requirements

### Prerequisites Software
- **Operating System**: macOS or Linux
- **AWS CLI**: v2.0+ 
- **Docker**: v20.0+
- **Git**: v2.0+
- **Internet Connection**: Required for downloading dependencies

### AWS Account Requirements
- **Active AWS Account** with billing enabled
- **IAM User** with programmatic access
- **Required AWS Permissions**:
  - EKS cluster management
  - VPC and networking
  - ECR registry access
  - IAM role management
  - S3 and DynamoDB access

### Estimated Costs
- **Development**: ~$50-75/month
- **Production**: ~$150-200/month
- **Staging**: ~$75-100/month

*Note: Costs vary by region and usage patterns*

## 🔧 Development

### Local Development Environment
```bash
# Install application dependencies
cd app
npm install

# Start development server with hot reload
npm run dev

# Run tests
npm test

# Run linting
npm run lint

# Run security audit
npm run security
```

### Docker Development
```bash
# Build development image
docker build -f docker/Dockerfile --target development -t aws-devops-app:dev ./app

# Run with development configuration
docker run -p 3000:3000 -v $(pwd)/app:/app aws-devops-app:dev

# Or use Docker Compose for full stack
cd docker
docker-compose up -d

# View logs
docker-compose logs -f app

# Stop services
docker-compose down
```

### Testing
```bash
# Run unit tests
cd app
npm test

# Run tests with coverage
npm test -- --coverage

# Run integration tests
npm run test:integration

# Load testing (if configured)
npm run test:load
```

## 🛠️ Utility Commands

### Application Management
```bash
# Show comprehensive system status
./scripts/utils.sh status

# Scale application (default: 3 replicas)
./scripts/utils.sh scale [number]

# Update application image
./scripts/utils.sh update [image-tag]

# Restart application pods
./scripts/utils.sh restart

# Get shell access to running pod
./scripts/utils.sh shell

# Port forward to local machine
./scripts/utils.sh port-forward [local-port]
```

### Monitoring and Debugging
```bash
# View real-time application logs
./scripts/utils.sh logs

# Run comprehensive health checks
./scripts/utils.sh test

# Check Kubernetes events
kubectl get events --sort-by='.lastTimestamp' -n aws-devops-app

# Monitor resource usage
kubectl top pods -n aws-devops-app
kubectl top nodes

# Debug networking
kubectl run netshoot --rm -i --restart=Never --image=nicolaka/netshoot -- /bin/bash
```

### Backup and Recovery
```bash
# Create backup of current state
./scripts/utils.sh backup

# List available backups
ls -la ./backups/

# Restore from backup (manual process)
kubectl apply -f ./backups/[backup-date]/k8s-resources.yaml
```

## 🐛 Troubleshooting

### Common Issues

#### 1. AWS Authentication Error
```bash
# Check AWS credentials
aws sts get-caller-identity

# Reconfigure if needed
aws configure

# Check region availability
aws ec2 describe-availability-zones --region us-west-2
```

#### 2. Docker Build Failures
```bash
# Check Docker is running
docker ps

# Clear Docker cache
docker system prune -a

# Rebuild with no cache
docker build --no-cache -f docker/Dockerfile -t aws-devops-app ./app
```

#### 3. Kubernetes Pods Not Starting
```bash
# Check pod status and events
kubectl describe pod <pod-name> -n aws-devops-app

# Check node resources
kubectl describe nodes

# Check for image pull issues
kubectl events -n aws-devops-app
```

#### 4. Load Balancer Not Accessible
```bash
# Check AWS Load Balancer Controller
kubectl get pods -n kube-system | grep aws-load-balancer-controller

# Check ingress status
kubectl describe ingress aws-devops-app-ingress -n aws-devops-app

# Verify security groups
aws ec2 describe-security-groups --filters "Name=tag:kubernetes.io/cluster/aws-devops-eks,Values=owned"
```

### Getting Help
- Check the [Troubleshooting Guide](docs/troubleshooting.md)
- Review [Setup Documentation](docs/setup.md)
- Search existing GitHub issues
- AWS Support (if you have a support plan)

## 🌍 Environments

### Development Environment
```bash
# Quick local setup for development
cd app
npm install
npm run dev

# Access locally at http://localhost:3000
curl http://localhost:3000/health
```

### Staging Environment
```bash
# Deploy to staging namespace
kubectl create namespace staging

# Update image with staging tag
sed -i.bak 's|namespace: aws-devops-app|namespace: staging|g' k8s/application.yaml

# Deploy to staging
kubectl apply -f k8s/ -n staging

# Test staging environment
STAGING_IP=$(kubectl get svc aws-devops-app-service -n staging -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
curl http://$STAGING_IP/health
```

### Production Environment
```bash
# Full production deployment
./scripts/deploy-infrastructure.sh
./scripts/deploy-application.sh

# Verify production deployment
./scripts/utils.sh status
./scripts/utils.sh test

# Monitor production health
kubectl get pods -n aws-devops-app
kubectl get hpa -n aws-devops-app
```

### Multi-Environment Management
```bash
# Switch between environments
kubectl config set-context --current --namespace=development
kubectl config set-context --current --namespace=staging  
kubectl config set-context --current --namespace=aws-devops-app  # production

# Deploy specific version to environment
./scripts/utils.sh update v1.2.3

# Compare environments
kubectl get pods --all-namespaces | grep aws-devops-app
```

## 🚀 Deployment Scenarios

### Scenario 1: First Time Setup (Complete Infrastructure)
```bash
# 1. Install prerequisites
./scripts/setup-prerequisites.sh

# 2. Configure AWS
aws configure

# 3. Deploy everything
./scripts/deploy-infrastructure.sh
./scripts/deploy-application.sh

# 4. Verify deployment
./scripts/utils.sh status
```

### Scenario 2: Application Update Only
```bash
# Update application code and redeploy
./scripts/deploy-application.sh

# Or update to specific version
./scripts/utils.sh update v2.0.0

# Monitor rollout
kubectl rollout status deployment/aws-devops-app -n aws-devops-app
```

### Scenario 3: Infrastructure Changes
```bash
# Modify terraform/variables.tf or terraform/*.tf files
# Then apply changes
cd terraform
terraform plan
terraform apply

# Update kubeconfig if cluster changed
aws eks update-kubeconfig --region us-west-2 --name aws-devops-eks
```

### Scenario 4: Emergency Rollback
```bash
# Quick rollback to previous version
kubectl rollout undo deployment/aws-devops-app -n aws-devops-app

# Or scale down temporarily
kubectl scale deployment aws-devops-app --replicas=0 -n aws-devops-app

# Check rollout history
kubectl rollout history deployment/aws-devops-app -n aws-devops-app
```

### Scenario 5: Complete Cleanup
```bash
# Remove everything (BE CAREFUL!)
./scripts/cleanup.sh

# This removes:
# - All AWS resources
# - Terraform state
# - Local Docker images
# - Kubernetes configurations
```

## 🔄 CI/CD Pipeline

### GitHub Actions Workflow
The project includes automated CI/CD pipeline that:

1. **On Pull Request**:
   - Runs tests and linting
   - Performs security scanning
   - Builds Docker image (no push)

2. **On Push to `develop`**:
   - Runs full test suite
   - Builds and pushes to ECR
   - Deploys to staging environment
   - Runs smoke tests

3. **On Push to `main`**:
   - Builds and pushes production image
   - Deploys to production environment
   - Runs verification tests
   - Sends notification

### Manual Pipeline Trigger
```bash
# Trigger deployment via GitHub API
curl -X POST \
  -H "Accept: application/vnd.github.v3+json" \
  -H "Authorization: token YOUR_TOKEN" \
  https://api.github.com/repos/YOUR_USERNAME/AWS-DevOps-Project/actions/workflows/ci-cd.yml/dispatches \
  -d '{"ref":"main"}'
```

### Local CI Testing
```bash
# Run the same tests as CI locally
cd app
npm run lint
npm test
npm run security

# Build production image locally
docker build -f docker/Dockerfile --target production -t aws-devops-app:test ./app

# Test image
docker run -p 3000:3000 aws-devops-app:test
```

## 📖 Documentation

- [Setup Guide](docs/setup.md)
- [Deployment Guide](docs/deployment.md)
- [Monitoring Guide](docs/monitoring.md)
- [Troubleshooting](docs/troubleshooting.md)

## 🔒 Security

- IAM roles with least privilege
- Pod security contexts
- Network policies
- Image vulnerability scanning
- Secrets management with AWS Secrets Manager

## 📊 Monitoring

### Application Metrics
```bash
# Access Prometheus metrics
kubectl port-forward svc/prometheus 9090:9090 -n monitoring
# Visit: http://localhost:9090

# View application metrics endpoint
curl http://your-app-url/api/v1/metrics
```

### Infrastructure Monitoring
```bash
# Check cluster resource usage
kubectl top nodes
kubectl top pods --all-namespaces

# View cluster events
kubectl get events --sort-by='.lastTimestamp' --all-namespaces

# Monitor HPA status
kubectl get hpa -n aws-devops-app -w
```

### Logging
```bash
# Application logs
kubectl logs -f deployment/aws-devops-app -n aws-devops-app

# System component logs
kubectl logs -f deployment/coredns -n kube-system
kubectl logs -f daemonset/aws-node -n kube-system

# Export logs for analysis
kubectl logs deployment/aws-devops-app -n aws-devops-app --since=1h > app-logs.txt
```

### Alerting
- Application health alerts via Prometheus AlertManager
- Infrastructure alerts via CloudWatch
- Custom business logic alerts
- PagerDuty/Slack integration ready

### Performance Monitoring
```bash
# Check response times
curl -w "@curl-format.txt" -o /dev/null -s http://your-app-url/health

# Load testing
kubectl run load-test --rm -i --restart=Never --image=busybox -- wget -q -O- http://aws-devops-app-service.aws-devops-app.svc.cluster.local/health

# Memory and CPU profiling
kubectl exec -it deployment/aws-devops-app -n aws-devops-app -- top
```

## 💰 Cost Optimization

### Cost Monitoring
```bash
# Check current AWS costs
aws ce get-cost-and-usage \
  --time-period Start=2024-01-01,End=2024-01-31 \
  --granularity MONTHLY \
  --metrics BlendedCost \
  --group-by Type=DIMENSION,Key=SERVICE

# Set up billing alerts
aws budgets create-budget \
  --account-id YOUR_ACCOUNT_ID \
  --budget file://budget.json
```

### Resource Optimization
```bash
# Right-size node groups
aws eks update-nodegroup-config \
  --cluster-name aws-devops-eks \
  --nodegroup-name main \
  --scaling-config minSize=1,maxSize=5,desiredSize=2

# Use Spot instances for development
kubectl apply -f - <<EOF
apiVersion: v1
kind: ConfigMap
metadata:
  name: spot-config
data:
  instance-types: "t3.medium,t3.large,m5.large"
  spot-allocation-strategy: "diversified"
EOF
```

### Auto-scaling Configuration
```bash
# Aggressive downscaling for development
kubectl patch hpa aws-devops-app-hpa -n aws-devops-app -p '{"spec":{"behavior":{"scaleDown":{"stabilizationWindowSeconds":60,"policies":[{"type":"Percent","value":100,"periodSeconds":60}]}}}}'

# Conservative scaling for production
kubectl patch hpa aws-devops-app-hpa -n aws-devops-app -p '{"spec":{"behavior":{"scaleDown":{"stabilizationWindowSeconds":300,"policies":[{"type":"Percent","value":25,"periodSeconds":60}]}}}}'
```

### Development Environment Shutdown
```bash
# Automated shutdown for development (save costs)
# Add to crontab: 0 18 * * 1-5 kubectl scale deployment aws-devops-app --replicas=0 -n development
# Add to crontab: 0 8 * * 1-5 kubectl scale deployment aws-devops-app --replicas=3 -n development

# Manual development environment management
kubectl scale deployment aws-devops-app --replicas=0 -n development  # Shut down
kubectl scale deployment aws-devops-app --replicas=3 -n development  # Start up
```

## 🚀 Performance Optimization

### Application Performance
```bash
# Enable Node.js clustering
export CLUSTER_MODE=true
./scripts/deploy-application.sh

# Configure memory optimization
kubectl patch deployment aws-devops-app -n aws-devops-app -p '{"spec":{"template":{"spec":{"containers":[{"name":"aws-devops-app","env":[{"name":"NODE_OPTIONS","value":"--max-old-space-size=512"}]}]}}}}'
```

### Infrastructure Performance
```bash
# Use faster instance types for production
# Update terraform/variables.tf
node_group_instance_types = ["c5.large", "c5.xlarge"]

# Enable EBS optimization
# Update terraform/infrastructure.tf with gp3 volumes
```

### Database Performance (if added)
```bash
# Configure connection pooling
kubectl create configmap db-config \
  --from-literal=DB_POOL_SIZE=20 \
  --from-literal=DB_POOL_TIMEOUT=30000 \
  -n aws-devops-app

# Use read replicas for scaling reads
# Configure in your database module
```

### Caching Strategy
```bash
# Add Redis for caching (optional)
helm repo add bitnami https://charts.bitnami.com/bitnami
helm install redis bitnami/redis -n aws-devops-app

# Configure application to use cache
kubectl patch deployment aws-devops-app -n aws-devops-app -p '{"spec":{"template":{"spec":{"containers":[{"name":"aws-devops-app","env":[{"name":"REDIS_URL","value":"redis://redis-master:6379"}]}]}}}}'
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Submit a pull request

## 📄 License

MIT License - see [LICENSE](LICENSE) file for details.