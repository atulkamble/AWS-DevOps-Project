#!/bin/bash

echo "=== EKS LoadBalancer Troubleshooting ==="
echo "Date: $(date)"
echo ""

# Check if kubectl is configured for EKS
echo "1. Checking EKS cluster connection..."
kubectl cluster-info | grep -E "(Kubernetes control plane|DNS)"

echo ""
echo "2. Checking AWS Load Balancer Controller..."
kubectl get pods -n kube-system | grep aws-load-balancer-controller || echo "AWS Load Balancer Controller not found"

echo ""
echo "3. Checking service and endpoints..."
kubectl get svc aws-devops-app-service -o wide
kubectl get endpoints aws-devops-app-service

echo ""
echo "4. Checking pods and their IPs..."
kubectl get pods -l app=aws-devops-app -o wide

echo ""
echo "5. Testing pod health internally..."
POD_NAME=$(kubectl get pods -l app=aws-devops-app -o jsonpath='{.items[0].metadata.name}')
if [ ! -z "$POD_NAME" ]; then
    echo "Testing pod: $POD_NAME"
    kubectl exec $POD_NAME -- curl -s -m 5 http://localhost:3000/health || echo "Internal health check failed"
    echo "Pod logs (last 10 lines):"
    kubectl logs $POD_NAME --tail=10
else
    echo "No pods found"
fi

echo ""
echo "6. Checking LoadBalancer external access..."
EXTERNAL_HOST=$(kubectl get svc aws-devops-app-service -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
if [ ! -z "$EXTERNAL_HOST" ]; then
    echo "External hostname: $EXTERNAL_HOST"
    echo "Testing external access..."
    timeout 10 curl -s http://$EXTERNAL_HOST/health || echo "External access failed or timed out"
else
    echo "No external hostname assigned yet"
fi

echo ""
echo "7. Checking events for errors..."
kubectl get events --field-selector involvedObject.name=aws-devops-app-service --sort-by=.metadata.creationTimestamp

echo ""
echo "8. Checking node readiness..."
kubectl get nodes -o wide

echo ""
echo "9. Service describe (for AWS annotations)..."
kubectl describe svc aws-devops-app-service

echo ""
echo "=== Troubleshooting Complete ==="
echo ""
echo "Common EKS LoadBalancer Issues:"
echo "1. AWS Load Balancer Controller not installed"
echo "2. Insufficient IAM permissions for worker nodes"
echo "3. Security groups blocking traffic"
echo "4. Subnets not properly tagged for LoadBalancer"
echo "5. Pods not ready or failing health checks"