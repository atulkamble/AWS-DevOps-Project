# Troubleshooting Guide

This guide helps you diagnose and resolve common issues with the AWS DevOps project.

## Quick Diagnostic Commands

```bash
# Overall system status
./scripts/utils.sh status

# Check application health
./scripts/utils.sh test

# View application logs
./scripts/utils.sh logs

# Check Kubernetes events
kubectl get events --sort-by='.lastTimestamp' -A
```

## Common Issues and Solutions

### 1. Infrastructure Deployment Issues

#### Issue: Terraform Backend Bucket Access Denied
```
Error: AccessDenied: Access Denied
```

**Cause**: Insufficient S3 permissions or bucket doesn't exist.

**Solution**:
```bash
# Check AWS credentials
aws sts get-caller-identity

# Verify S3 access
aws s3 ls

# Create bucket manually if needed
aws s3 mb s3://your-terraform-state-bucket --region us-west-2
```

#### Issue: EKS Cluster Creation Failed
```
Error: creating EKS Cluster: InvalidParameterException: Role ARN is invalid
```

**Cause**: IAM role doesn't exist or lacks required permissions.

**Solution**:
```bash
# Check IAM permissions
aws iam list-attached-role-policies --role-name eks-cluster-role

# Create missing IAM policy
aws iam attach-role-policy \
  --role-name eks-cluster-role \
  --policy-arn arn:aws:iam::aws:policy/AmazonEKSClusterPolicy
```

#### Issue: VPC CIDR Conflicts
```
Error: InvalidVpcPeeringConnectionId.NotFound
```

**Cause**: CIDR block conflicts with existing VPCs.

**Solution**:
```bash
# Check existing VPCs
aws ec2 describe-vpcs --query 'Vpcs[].CidrBlock'

# Update terraform.tfvars with different CIDR
vpc_cidr = "10.1.0.0/16"
```

### 2. Application Deployment Issues

#### Issue: Image Pull Errors
```
ErrImagePull: pull access denied for repository
```

**Cause**: ECR authentication or image doesn't exist.

**Solution**:
```bash
# Login to ECR
aws ecr get-login-password --region us-west-2 | docker login --username AWS --password-stdin <account-id>.dkr.ecr.us-west-2.amazonaws.com

# Check if image exists
aws ecr list-images --repository-name aws-devops-app

# Rebuild and push image
./scripts/deploy-application.sh
```

#### Issue: Pods Stuck in Pending State
```
Events:
  Warning  FailedScheduling  pod has unbound immediate PersistentVolumeClaims
```

**Cause**: Insufficient cluster resources or storage issues.

**Solution**:
```bash
# Check node capacity
kubectl describe nodes

# Check available resources
kubectl top nodes

# Scale cluster if needed
aws eks update-nodegroup-config \
  --cluster-name aws-devops-eks \
  --nodegroup-name main \
  --scaling-config desiredSize=5
```

#### Issue: Application Not Responding
```
curl: (7) Failed to connect to localhost port 8080: Connection refused
```

**Cause**: Service configuration or pod health issues.

**Solution**:
```bash
# Check pod status
kubectl get pods -n aws-devops-app

# Check service endpoints
kubectl get endpoints -n aws-devops-app

# Check ingress
kubectl describe ingress aws-devops-app-ingress -n aws-devops-app

# Test internal connectivity
kubectl run test-pod --rm -i --restart=Never --image=curlimages/curl -- curl aws-devops-app-service.aws-devops-app.svc.cluster.local/health
```

### 3. Networking Issues

#### Issue: Load Balancer Not Created
```
Events:
  Warning  SyncLoadBalancerFailed  Error syncing load balancer
```

**Cause**: AWS Load Balancer Controller not installed or configured.

**Solution**:
```bash
# Check ALB controller
kubectl get pods -n kube-system | grep aws-load-balancer-controller

# Reinstall ALB controller
helm repo add eks https://aws.github.io/eks-charts
helm install aws-load-balancer-controller eks/aws-load-balancer-controller \
  -n kube-system \
  --set clusterName=aws-devops-eks

# Check IAM permissions
aws iam list-attached-role-policies --role-name aws-devops-eks-aws-load-balancer-controller
```

#### Issue: DNS Resolution Failures
```
nslookup: can't resolve 'aws-devops-app-service.aws-devops-app.svc.cluster.local'
```

**Cause**: CoreDNS issues or network policies blocking traffic.

**Solution**:
```bash
# Check CoreDNS
kubectl get pods -n kube-system | grep coredns

# Restart CoreDNS
kubectl rollout restart deployment/coredns -n kube-system

# Check network policies
kubectl get networkpolicies -n aws-devops-app

# Test DNS resolution
kubectl run test-dns --rm -i --restart=Never --image=busybox -- nslookup kubernetes.default.svc.cluster.local
```

#### Issue: External Traffic Not Reaching Pods
```
timeout: external load balancer not reachable
```

**Cause**: Security groups, NACLs, or ingress configuration.

**Solution**:
```bash
# Check security groups
aws ec2 describe-security-groups --filters "Name=tag:kubernetes.io/cluster/aws-devops-eks,Values=owned"

# Verify ALB creation
aws elbv2 describe-load-balancers --query 'LoadBalancers[?contains(LoadBalancerName, `k8s-awsdevop`)]'

# Check ingress annotations
kubectl describe ingress aws-devops-app-ingress -n aws-devops-app
```

### 4. Performance Issues

#### Issue: High Resource Usage
```
Warning: pod exceeded CPU/memory limits
```

**Cause**: Insufficient resource allocation or resource leaks.

**Solution**:
```bash
# Check resource usage
kubectl top pods -n aws-devops-app

# Analyze metrics
kubectl get hpa -n aws-devops-app

# Update resource limits
kubectl patch deployment aws-devops-app -n aws-devops-app -p '{"spec":{"template":{"spec":{"containers":[{"name":"aws-devops-app","resources":{"limits":{"cpu":"1000m","memory":"1Gi"}}}]}}}}'

# Scale horizontally
kubectl scale deployment aws-devops-app --replicas=5 -n aws-devops-app
```

#### Issue: Slow Application Response
```
High latency detected: 95th percentile > 500ms
```

**Cause**: Database bottlenecks, inefficient code, or resource constraints.

**Solution**:
```bash
# Check application logs
kubectl logs -f deployment/aws-devops-app -n aws-devops-app

# Monitor performance metrics
kubectl port-forward svc/prometheus 9090:9090 -n monitoring

# Profile application
kubectl exec -it deployment/aws-devops-app -n aws-devops-app -- npm run profile

# Optimize database queries
kubectl exec -it deployment/aws-devops-app -n aws-devops-app -- npm run analyze-queries
```

### 5. Security Issues

#### Issue: Pod Security Policy Violations
```
Error: pods "aws-devops-app-xxx" is forbidden: unable to validate against any pod security policy
```

**Cause**: Strict pod security policies or contexts.

**Solution**:
```bash
# Check pod security context
kubectl describe pod <pod-name> -n aws-devops-app

# Update security context in deployment
kubectl patch deployment aws-devops-app -n aws-devops-app -p '{"spec":{"template":{"spec":{"securityContext":{"runAsNonRoot":true,"runAsUser":1001}}}}}'

# Check pod security policies
kubectl get psp
```

#### Issue: RBAC Permission Denied
```
Error: services is forbidden: User "system:serviceaccount:aws-devops-app:default" cannot get resource "services"
```

**Cause**: Insufficient RBAC permissions.

**Solution**:
```bash
# Check current permissions
kubectl auth can-i --list --as=system:serviceaccount:aws-devops-app:aws-devops-app

# Create service account with proper RBAC
kubectl apply -f - <<EOF
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: aws-devops-app-role
  namespace: aws-devops-app
rules:
- apiGroups: [""]
  resources: ["services", "endpoints"]
  verbs: ["get", "list"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: aws-devops-app-binding
  namespace: aws-devops-app
subjects:
- kind: ServiceAccount
  name: aws-devops-app
  namespace: aws-devops-app
roleRef:
  kind: Role
  name: aws-devops-app-role
  apiGroup: rbac.authorization.k8s.io
EOF
```

### 6. Monitoring Issues

#### Issue: Prometheus Not Scraping Metrics
```
No data points found for query
```

**Cause**: Service discovery configuration or network policies.

**Solution**:
```bash
# Check Prometheus targets
kubectl port-forward svc/prometheus 9090:9090 -n monitoring
# Go to http://localhost:9090/targets

# Verify service annotations
kubectl describe svc aws-devops-app-service -n aws-devops-app

# Add Prometheus annotations
kubectl patch svc aws-devops-app-service -n aws-devops-app -p '{"metadata":{"annotations":{"prometheus.io/scrape":"true","prometheus.io/port":"3000","prometheus.io/path":"/api/v1/metrics"}}}'

# Check network policies
kubectl get networkpolicies -n aws-devops-app
```

#### Issue: Grafana Dashboard Not Loading
```
Dashboard not found or data source error
```

**Cause**: Data source configuration or dashboard import issues.

**Solution**:
```bash
# Check Grafana pod
kubectl get pods -n monitoring | grep grafana

# Check data source configuration
kubectl exec -it deployment/grafana -n monitoring -- cat /etc/grafana/provisioning/datasources/datasource.yaml

# Reimport dashboards
kubectl apply -f monitoring/grafana-dashboards.yaml
```

### 7. CI/CD Issues

#### Issue: GitHub Actions Build Failing
```
Error: Docker build failed
```

**Cause**: Dockerfile issues, dependency problems, or build context.

**Solution**:
```bash
# Test build locally
docker build -f docker/Dockerfile -t test-build ./app

# Check build context
ls -la app/

# Review GitHub Actions logs
# Update .github/workflows/ci-cd.yml if needed

# Check secrets configuration
# AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY in GitHub repo settings
```

#### Issue: ECR Push Permission Denied
```
Error: denied: User: arn:aws:iam::xxx:user/github-actions is not authorized to perform: ecr:BatchCheckLayerAvailability
```

**Cause**: GitHub Actions IAM user lacks ECR permissions.

**Solution**:
```bash
# Create IAM policy for GitHub Actions
aws iam create-policy \
  --policy-name GitHubActionsECRPolicy \
  --policy-document '{
    "Version": "2012-10-17",
    "Statement": [
      {
        "Effect": "Allow",
        "Action": [
          "ecr:BatchCheckLayerAvailability",
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage",
          "ecr:GetAuthorizationToken",
          "ecr:PutImage",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload"
        ],
        "Resource": "*"
      }
    ]
  }'

# Attach policy to GitHub Actions user
aws iam attach-user-policy \
  --user-name github-actions \
  --policy-arn arn:aws:iam::ACCOUNT_ID:policy/GitHubActionsECRPolicy
```

## Diagnostic Tools and Commands

### Cluster Diagnostics
```bash
# Cluster information
kubectl cluster-info dump > cluster-dump.txt

# Node information
kubectl describe nodes > nodes-info.txt

# Resource usage
kubectl top nodes
kubectl top pods -A

# Events across all namespaces
kubectl get events --sort-by='.lastTimestamp' -A > events.txt
```

### Application Diagnostics
```bash
# Application logs
kubectl logs --previous -l app=aws-devops-app -n aws-devops-app > app-logs.txt

# Describe problematic pods
kubectl describe pods -l app=aws-devops-app -n aws-devops-app > pod-details.txt

# Network connectivity test
kubectl run netshoot --rm -i --restart=Never --image=nicolaka/netshoot -- /bin/bash
```

### Performance Analysis
```bash
# Resource utilization over time
kubectl top pods -n aws-devops-app --containers

# Memory and CPU usage
kubectl exec -it deployment/aws-devops-app -n aws-devops-app -- top

# Application performance metrics
curl http://localhost:8080/api/v1/metrics
```

### Security Audit
```bash
# Check pod security contexts
kubectl get pods -n aws-devops-app -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.spec.securityContext}{"\n"}{end}'

# Audit RBAC permissions
kubectl auth can-i --list --as=system:serviceaccount:aws-devops-app:aws-devops-app

# Network policy analysis
kubectl describe networkpolicies -n aws-devops-app
```

## Emergency Procedures

### Application Recovery
```bash
# Emergency scale down
kubectl scale deployment aws-devops-app --replicas=0 -n aws-devops-app

# Rollback to previous version
kubectl rollout undo deployment/aws-devops-app -n aws-devops-app

# Emergency pod restart
kubectl delete pods -l app=aws-devops-app -n aws-devops-app
```

### Cluster Recovery
```bash
# Drain problematic node
kubectl drain <node-name> --ignore-daemonsets --delete-emptydir-data

# Restart critical components
kubectl rollout restart deployment/coredns -n kube-system
kubectl rollout restart daemonset/aws-node -n kube-system

# Force node replacement
aws eks update-nodegroup-config \
  --cluster-name aws-devops-eks \
  --nodegroup-name main \
  --scaling-config minSize=0,maxSize=10,desiredSize=0

aws eks update-nodegroup-config \
  --cluster-name aws-devops-eks \
  --nodegroup-name main \
  --scaling-config minSize=1,maxSize=10,desiredSize=3
```

### Data Recovery
```bash
# Restore from backup
./scripts/utils.sh restore

# Emergency backup
kubectl get all -n aws-devops-app -o yaml > emergency-backup-$(date +%Y%m%d-%H%M%S).yaml

# Export persistent data (if any)
kubectl exec -it deployment/aws-devops-app -n aws-devops-app -- tar czf - /app/data | cat > app-data-backup.tar.gz
```

## Prevention Strategies

### Monitoring and Alerting
```bash
# Set up comprehensive monitoring
kubectl apply -f monitoring/

# Configure alerting rules
kubectl apply -f monitoring/alert-rules.yaml

# Test alert notifications
kubectl port-forward svc/alertmanager 9093:9093 -n monitoring
```

### Automated Testing
```bash
# Health check automation
kubectl apply -f - <<EOF
apiVersion: batch/v1
kind: CronJob
metadata:
  name: health-check
  namespace: aws-devops-app
spec:
  schedule: "*/5 * * * *"
  jobTemplate:
    spec:
      template:
        spec:
          containers:
          - name: health-check
            image: curlimages/curl
            command:
            - curl
            - -f
            - aws-devops-app-service/health
          restartPolicy: Never
EOF
```

### Backup Automation
```bash
# Automated backup schedule
kubectl apply -f - <<EOF
apiVersion: batch/v1
kind: CronJob
metadata:
  name: backup-job
  namespace: aws-devops-app
spec:
  schedule: "0 2 * * *"
  jobTemplate:
    spec:
      template:
        spec:
          containers:
          - name: backup
            image: amazon/aws-cli
            command:
            - /bin/sh
            - -c
            - |
              kubectl get all -n aws-devops-app -o yaml > /backup/k8s-backup-$(date +%Y%m%d).yaml
              aws s3 cp /backup/ s3://your-backup-bucket/ --recursive
          restartPolicy: Never
EOF
```

## Getting Help

### Community Resources
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [AWS EKS User Guide](https://docs.aws.amazon.com/eks/)
- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)

### Support Channels
1. Check GitHub Issues for known problems
2. AWS Support (if you have a support plan)
3. Kubernetes Slack community
4. Stack Overflow with relevant tags

### Creating Support Tickets
When creating support tickets, include:
1. Complete error messages
2. Relevant log outputs
3. Output of diagnostic commands
4. Steps to reproduce the issue
5. Infrastructure configuration details