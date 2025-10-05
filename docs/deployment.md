# Deployment Guide

This guide covers deploying the AWS DevOps project infrastructure and application.

## Overview

The deployment process consists of three main phases:
1. **Infrastructure Deployment** - EKS cluster, VPC, ECR
2. **Application Deployment** - Build and deploy the Node.js application
3. **Monitoring Setup** - Prometheus, Grafana, and alerting

## Phase 1: Infrastructure Deployment

### Step 1: Deploy Infrastructure

```bash
./scripts/deploy-infrastructure.sh
```

This script will:
- Create S3 bucket for Terraform state
- Create DynamoDB table for state locking
- Deploy VPC with public/private subnets
- Create EKS cluster with managed node groups
- Set up ECR repository
- Install cluster autoscaler and AWS Load Balancer Controller

### Step 2: Verify Infrastructure

```bash
# Check cluster status
kubectl cluster-info
kubectl get nodes

# Check AWS resources
aws eks list-clusters
aws ecr describe-repositories
```

### Infrastructure Components

#### VPC Configuration
- **CIDR**: 10.0.0.0/16
- **Public Subnets**: 10.0.101.0/24, 10.0.102.0/24, 10.0.103.0/24
- **Private Subnets**: 10.0.1.0/24, 10.0.2.0/24, 10.0.3.0/24
- **Availability Zones**: 3 AZs for high availability

#### EKS Cluster
- **Version**: Kubernetes 1.28
- **Node Group**: t3.medium instances
- **Scaling**: 1-10 nodes (3 desired)
- **Features**: Cluster autoscaler, ALB controller

#### Security
- **Network Policies**: Restrict pod-to-pod communication
- **Security Groups**: Minimal required access
- **IAM Roles**: Least privilege principle
- **Pod Security**: Non-root containers, read-only filesystems

## Phase 2: Application Deployment

### Step 1: Deploy Application

```bash
./scripts/deploy-application.sh
```

This script will:
- Build Docker image from source
- Push image to ECR
- Update Kubernetes manifests
- Deploy application to EKS
- Configure horizontal pod autoscaling
- Set up ingress with ALB

### Step 2: Verify Application

```bash
# Check application status
./scripts/utils.sh status

# View logs
./scripts/utils.sh logs

# Test health endpoint
kubectl port-forward svc/aws-devops-app-service 8080:80 -n aws-devops-app
curl http://localhost:8080/health
```

### Application Architecture

#### Components
- **Deployment**: 3 replicas for high availability
- **Service**: ClusterIP with ALB ingress
- **HPA**: CPU/Memory based scaling (3-20 replicas)
- **ConfigMap**: Environment configuration
- **Secrets**: Sensitive data (JWT keys, API keys)

#### Health Checks
- **Liveness Probe**: `/health/live` - Container restart if failing
- **Readiness Probe**: `/health/ready` - Traffic routing control
- **Startup Probe**: Initial health check with longer timeout

#### Resource Management
- **Requests**: 100m CPU, 128Mi memory
- **Limits**: 500m CPU, 512Mi memory
- **QoS Class**: Burstable for cost optimization

## Phase 3: Monitoring Setup

### Step 1: Deploy Monitoring Stack

```bash
# Deploy Prometheus and monitoring components
kubectl apply -f monitoring/prometheus.yaml -n monitoring

# Verify monitoring
kubectl get pods -n monitoring
```

### Step 2: Access Monitoring

```bash
# Port forward to Prometheus
kubectl port-forward svc/prometheus 9090:9090 -n monitoring

# Access Prometheus UI
open http://localhost:9090
```

### Monitoring Components

#### Prometheus
- **Metrics Collection**: Application and infrastructure metrics
- **Retention**: 200h (configurable)
- **Targets**: Kubernetes API, nodes, pods, services

#### Alerting Rules
- High error rate (>10% 5xx responses)
- High latency (>500ms 95th percentile)
- Pod crash looping
- High resource usage (CPU >80%, Memory >80%)
- Pod not ready
- Service down

#### Grafana Dashboards
- Application performance metrics
- Infrastructure monitoring
- Kubernetes cluster overview
- Custom business metrics

## Deployment Strategies

### Blue-Green Deployment

```bash
# Deploy new version to staging
kubectl apply -f k8s/application.yaml -n staging

# Test staging environment
./scripts/test-staging.sh

# Switch traffic to new version
kubectl patch ingress aws-devops-app-ingress -n aws-devops-app -p '{"spec":{"rules":[{"host":"your-domain.com","http":{"paths":[{"path":"/","pathType":"Prefix","backend":{"service":{"name":"aws-devops-app-service-v2","port":{"number":80}}}}]}}]}}'
```

### Rolling Updates

```bash
# Update image tag
./scripts/utils.sh update v2.0.0

# Monitor rollout
kubectl rollout status deployment/aws-devops-app -n aws-devops-app

# Rollback if needed
kubectl rollout undo deployment/aws-devops-app -n aws-devops-app
```

### Canary Deployment

```bash
# Deploy canary version with traffic splitting
kubectl apply -f k8s/canary-deployment.yaml

# Gradually increase traffic
kubectl patch virtualservice aws-devops-app -p '{"spec":{"http":[{"match":[{"headers":{"canary":{"exact":"true"}}}],"route":[{"destination":{"host":"aws-devops-app-canary"}}]},{"route":[{"destination":{"host":"aws-devops-app","weight":90}},{"destination":{"host":"aws-devops-app-canary","weight":10}}]}]}}'
```

## Environment Management

### Development Environment

```bash
# Deploy to development namespace
kubectl create namespace development
kubectl apply -f k8s/ -n development

# Use development configuration
export NODE_ENV=development
```

### Staging Environment

```bash
# Deploy to staging namespace
kubectl create namespace staging
kubectl apply -f k8s/ -n staging

# Run integration tests
./scripts/run-tests.sh staging
```

### Production Environment

```bash
# Deploy to production (default namespace)
kubectl apply -f k8s/ -n aws-devops-app

# Enable production monitoring
kubectl apply -f monitoring/ -n monitoring
```

## Configuration Management

### Environment Variables

Update configuration in ConfigMap:

```bash
kubectl create configmap app-config \
  --from-literal=NODE_ENV=production \
  --from-literal=LOG_LEVEL=info \
  --from-literal=PORT=3000 \
  -n aws-devops-app
```

### Secrets Management

```bash
# Create secrets
kubectl create secret generic app-secrets \
  --from-literal=JWT_SECRET=your-secret-key \
  --from-literal=API_KEY=your-api-key \
  -n aws-devops-app

# Use AWS Secrets Manager (recommended for production)
aws secretsmanager create-secret \
  --name aws-devops-app/jwt-secret \
  --secret-string "your-super-secret-jwt-key"
```

### SSL/TLS Configuration

```bash
# Request ACM certificate
aws acm request-certificate \
  --domain-name your-domain.com \
  --validation-method DNS

# Update ingress with certificate ARN
kubectl patch ingress aws-devops-app-ingress -n aws-devops-app -p '{"metadata":{"annotations":{"alb.ingress.kubernetes.io/certificate-arn":"arn:aws:acm:region:account:certificate/cert-id"}}}'
```

## Scaling and Performance

### Horizontal Pod Autoscaling

```bash
# Check HPA status
kubectl get hpa -n aws-devops-app

# Update HPA configuration
kubectl patch hpa aws-devops-app-hpa -n aws-devops-app -p '{"spec":{"maxReplicas":50,"metrics":[{"type":"Resource","resource":{"name":"cpu","target":{"type":"Utilization","averageUtilization":50}}}]}}'
```

### Cluster Autoscaling

```bash
# Check cluster autoscaler logs
kubectl logs -f deployment/cluster-autoscaler -n kube-system

# Update node group scaling
aws eks update-nodegroup-config \
  --cluster-name aws-devops-eks \
  --nodegroup-name main \
  --scaling-config minSize=1,maxSize=20,desiredSize=5
```

### Performance Optimization

```bash
# Check resource usage
kubectl top pods -n aws-devops-app
kubectl top nodes

# Optimize resource requests/limits
kubectl patch deployment aws-devops-app -n aws-devops-app -p '{"spec":{"template":{"spec":{"containers":[{"name":"aws-devops-app","resources":{"requests":{"cpu":"200m","memory":"256Mi"},"limits":{"cpu":"1000m","memory":"1Gi"}}}]}}}}'
```

## Troubleshooting

### Common Issues

#### Pods Not Starting
```bash
# Check pod status and events
kubectl describe pod <pod-name> -n aws-devops-app
kubectl get events -n aws-devops-app --sort-by='.lastTimestamp'

# Check logs
kubectl logs <pod-name> -n aws-devops-app
```

#### Image Pull Errors
```bash
# Verify ECR login
aws ecr get-login-password --region us-west-2 | docker login --username AWS --password-stdin <account-id>.dkr.ecr.us-west-2.amazonaws.com

# Check image exists
aws ecr list-images --repository-name aws-devops-app
```

#### Load Balancer Issues
```bash
# Check ALB controller logs
kubectl logs -f deployment/aws-load-balancer-controller -n kube-system

# Verify ingress status
kubectl describe ingress aws-devops-app-ingress -n aws-devops-app
```

#### Networking Issues
```bash
# Test pod connectivity
kubectl run test-pod --rm -i --restart=Never --image=nicolaka/netshoot -- /bin/bash

# Check DNS resolution
kubectl run test-dns --rm -i --restart=Never --image=busybox -- nslookup aws-devops-app-service.aws-devops-app.svc.cluster.local
```

## Security Best Practices

### Image Scanning
```bash
# Scan images with Trivy
trivy image <account-id>.dkr.ecr.us-west-2.amazonaws.com/aws-devops-app:latest

# Enable ECR vulnerability scanning
aws ecr put-image-scanning-configuration \
  --repository-name aws-devops-app \
  --image-scanning-configuration scanOnPush=true
```

### Network Policies
```bash
# Apply network policies
kubectl apply -f k8s/policies.yaml

# Test network isolation
kubectl run test-pod --rm -i --restart=Never --image=nicolaka/netshoot -n aws-devops-app -- curl aws-devops-app-service
```

### RBAC
```bash
# Check service account permissions
kubectl auth can-i --list --as=system:serviceaccount:aws-devops-app:aws-devops-app

# Create least privilege roles
kubectl apply -f k8s/rbac.yaml
```

## Backup and Recovery

### Backup Application State
```bash
# Backup using utils script
./scripts/utils.sh backup

# Manual backup
kubectl get all -n aws-devops-app -o yaml > backup-$(date +%Y%m%d).yaml
```

### Disaster Recovery
```bash
# Restore from backup
kubectl apply -f backup-20231025.yaml

# Restore Terraform state
terraform import aws_eks_cluster.cluster aws-devops-eks
```

## Cost Optimization

### Right-sizing Resources
```bash
# Analyze resource usage
kubectl top pods -n aws-devops-app --containers

# Use Spot instances for development
aws eks create-nodegroup \
  --cluster-name aws-devops-eks \
  --nodegroup-name spot-nodes \
  --capacity-type SPOT \
  --instance-types t3.medium,t3.large
```

### Auto-shutdown for Development
```bash
# Scale down development environment
kubectl scale deployment aws-devops-app --replicas=0 -n development

# Schedule auto-shutdown with cron
0 18 * * 1-5 kubectl scale deployment aws-devops-app --replicas=0 -n development
```

## Next Steps

After successful deployment:
1. Set up monitoring and alerting
2. Configure CI/CD pipelines
3. Implement security scanning
4. Set up backup and disaster recovery
5. Performance testing and optimization

For detailed monitoring setup, see [Monitoring Guide](monitoring.md).