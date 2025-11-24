#!/bin/bash

# Load configuration
if [ ! -f "minimal-config.txt" ]; then
    echo "Error: minimal-config.txt not found. Run ./minimal-deploy.sh first"
    exit 1
fi

source minimal-config.txt

echo "Running ECS task..."
echo "Cluster: $ECS_CLUSTER"
echo "Task: $TASK_FAMILY"
echo ""

# Run the task
TASK_ARN=$(aws ecs run-task \
    --cluster $ECS_CLUSTER \
    --launch-type FARGATE \
    --task-definition $TASK_FAMILY \
    --network-configuration "awsvpcConfiguration={subnets=[$SUBNET],securityGroups=[$SECURITY_GROUP],assignPublicIp=ENABLED}" \
    --region $AWS_REGION \
    --query 'tasks[0].taskArn' \
    --output text)

if [ -z "$TASK_ARN" ]; then
    echo "Error: Failed to run task"
    exit 1
fi

echo "✓ Task started: $TASK_ARN"
echo ""
echo "Waiting for task to start (this may take 30-60 seconds)..."

# Wait for task to be running
sleep 30

# Get task details
TASK_ID=$(echo $TASK_ARN | cut -d'/' -f3)
TASK_INFO=$(aws ecs describe-tasks \
    --cluster $ECS_CLUSTER \
    --tasks $TASK_ARN \
    --region $AWS_REGION)

TASK_STATUS=$(echo $TASK_INFO | jq -r '.tasks[0].lastStatus')
ENI_ID=$(echo $TASK_INFO | jq -r '.tasks[0].attachments[0].details[] | select(.name=="networkInterfaceId") | .value')

echo "Task Status: $TASK_STATUS"

if [ ! -z "$ENI_ID" ] && [ "$ENI_ID" != "null" ]; then
    # Get public IP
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
        echo "To view logs:"
        echo "aws logs tail /ecs/user-registration-app --follow --region $AWS_REGION"
        echo ""
        echo "To stop the task:"
        echo "aws ecs stop-task --cluster $ECS_CLUSTER --task $TASK_ID --region $AWS_REGION"
        echo ""
    else
        echo "Waiting for public IP... (task may still be starting)"
        echo "Run this command in a minute to check status:"
        echo "./get-task-ip.sh"
    fi
else
    echo "Task is starting... Run ./get-task-ip.sh in a minute to get the IP address"
fi

# Save task info
echo "TASK_ID=$TASK_ID" > current-task.txt
echo "TASK_ARN=$TASK_ARN" >> current-task.txt

