#!/bin/bash

echo "=== EKS LoadBalancer Quick Fix ==="

# Apply the updated service configuration
echo "1. Applying updated service configuration..."
kubectl apply -f k8s/service.yaml

echo ""
echo "2. Restarting deployment to ensure fresh pods..."
kubectl rollout restart deployment/aws-devops-app

echo ""
echo "3. Waiting for deployment to be ready..."
kubectl rollout status deployment/aws-devops-app --timeout=300s

echo ""
echo "4. Checking service status..."
kubectl get svc aws-devops-app-service

echo ""
echo "5. Waiting for LoadBalancer to get external IP..."
echo "This may take 2-3 minutes..."
kubectl get svc aws-devops-app-service --watch --timeout=300s

echo ""
echo "=== Fix Complete ==="
echo "If still not working, run: ./scripts/troubleshoot-eks-lb.sh"