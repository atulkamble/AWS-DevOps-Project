#!/bin/bash

echo "=== LoadBalancer Troubleshooting Script ==="
echo "Date: $(date)"
echo ""

echo "1. Checking service status..."
kubectl get services -o wide

echo ""
echo "2. Describing LoadBalancer service..."
kubectl describe service aws-devops-app-service

echo ""
echo "3. Checking pods status..."
kubectl get pods -o wide

echo ""
echo "4. Checking deployment status..."
kubectl get deployment aws-devops-app

echo ""
echo "5. Checking pod logs..."
POD_NAME=$(kubectl get pods -l app=aws-devops-app -o jsonpath='{.items[0].metadata.name}')
if [ ! -z "$POD_NAME" ]; then
    echo "Pod: $POD_NAME"
    kubectl logs $POD_NAME --tail=20
else
    echo "No pods found for app=aws-devops-app"
fi

echo ""
echo "6. Testing pod health directly..."
if [ ! -z "$POD_NAME" ]; then
    echo "Testing health endpoint on pod..."
    kubectl exec $POD_NAME -- curl -s http://localhost:3000/health || echo "Health check failed"
fi

echo ""
echo "7. Checking events..."
kubectl get events --sort-by=.metadata.creationTimestamp

echo ""
echo "8. LoadBalancer external IP status..."
EXTERNAL_IP=$(kubectl get service aws-devops-app-service -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
if [ ! -z "$EXTERNAL_IP" ]; then
    echo "External hostname: $EXTERNAL_IP"
    echo "Testing external endpoint..."
    curl -s -m 10 http://$EXTERNAL_IP/health || echo "External health check failed"
else
    echo "No external IP/hostname assigned yet"
fi

echo ""
echo "=== Troubleshooting Complete ==="