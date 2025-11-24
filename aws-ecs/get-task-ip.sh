#!/bin/bash

# Load configuration
if [ ! -f "minimal-config.txt" ]; then
    echo "Error: minimal-config.txt not found. Run ./minimal-deploy.sh first"
    exit 1
fi

if [ ! -f "current-task.txt" ]; then
    echo "Error: No running task found. Run ./run-task.sh first"
    exit 1
fi

source minimal-config.txt
source current-task.txt

echo "Checking task status..."
echo ""

TASK_INFO=$(aws ecs describe-tasks \
    --cluster $ECS_CLUSTER \
    --tasks $TASK_ARN \
    --region $AWS_REGION)

TASK_STATUS=$(echo $TASK_INFO | jq -r '.tasks[0].lastStatus')
ENI_ID=$(echo $TASK_INFO | jq -r '.tasks[0].attachments[0].details[] | select(.name=="networkInterfaceId") | .value')

echo "Task Status: $TASK_STATUS"

if [ "$TASK_STATUS" != "RUNNING" ]; then
    echo "Task is not yet running. Status: $TASK_STATUS"
    echo "Wait a moment and try again."
    exit 0
fi

if [ ! -z "$ENI_ID" ] && [ "$ENI_ID" != "null" ]; then
    PUBLIC_IP=$(aws ec2 describe-network-interfaces \
        --network-interface-ids $ENI_ID \
        --region $AWS_REGION \
        --query 'NetworkInterfaces[0].Association.PublicIp' \
        --output text)
    
    if [ ! -z "$PUBLIC_IP" ] && [ "$PUBLIC_IP" != "None" ]; then
        echo ""
        echo "=========================================="
        echo "✓ Your application is running!"
        echo "=========================================="
        echo ""
        echo "Access your application at:"
        echo "http://$PUBLIC_IP:3000"
        echo ""
        echo "API Health Check:"
        echo "http://$PUBLIC_IP:3000/health"
        echo ""
        
        # Test the health endpoint
        echo "Testing health endpoint..."
        sleep 2
        curl -s http://$PUBLIC_IP:3000/health && echo "" || echo "Health check failed (may still be starting)"
    else
        echo "Public IP not yet assigned"
    fi
else
    echo "Network interface not found"
fi

