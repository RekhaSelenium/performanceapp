#!/bin/bash

# Configuration
AWS_REGION="us-east-1"
ECR_REPOSITORY_NAME="user-registration-app"
ECS_CLUSTER_NAME="user-registration-cluster"
ECS_SERVICE_NAME="user-registration-service"
TASK_FAMILY="user-registration-app"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${YELLOW}Starting deployment process...${NC}"

# Get AWS Account ID
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
if [ -z "$AWS_ACCOUNT_ID" ]; then
    echo -e "${RED}Error: Unable to get AWS Account ID. Please check your AWS credentials.${NC}"
    exit 1
fi

echo -e "${GREEN}AWS Account ID: $AWS_ACCOUNT_ID${NC}"

# Create ECR repository if it doesn't exist
echo -e "${YELLOW}Checking ECR repository...${NC}"
aws ecr describe-repositories --repository-names $ECR_REPOSITORY_NAME --region $AWS_REGION 2>/dev/null
if [ $? -ne 0 ]; then
    echo -e "${YELLOW}Creating ECR repository...${NC}"
    aws ecr create-repository --repository-name $ECR_REPOSITORY_NAME --region $AWS_REGION
fi

# Login to ECR
echo -e "${YELLOW}Logging into ECR...${NC}"
aws ecr get-login-password --region $AWS_REGION | docker login --username AWS --password-stdin $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com

# Build Docker image
echo -e "${YELLOW}Building Docker image...${NC}"
docker build -t $ECR_REPOSITORY_NAME:latest ..

# Tag Docker image
echo -e "${YELLOW}Tagging Docker image...${NC}"
docker tag $ECR_REPOSITORY_NAME:latest $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$ECR_REPOSITORY_NAME:latest

# Push Docker image to ECR
echo -e "${YELLOW}Pushing Docker image to ECR...${NC}"
docker push $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$ECR_REPOSITORY_NAME:latest

# Create CloudWatch Log Group if it doesn't exist
echo -e "${YELLOW}Creating CloudWatch Log Group...${NC}"
aws logs create-log-group --log-group-name /ecs/user-registration-app --region $AWS_REGION 2>/dev/null || true

# Update task definition with actual values
echo -e "${YELLOW}Updating task definition...${NC}"
sed -e "s/YOUR_ACCOUNT_ID/$AWS_ACCOUNT_ID/g" \
    -e "s/YOUR_REGION/$AWS_REGION/g" \
    task-definition.json > task-definition-updated.json

# Register new task definition
echo -e "${YELLOW}Registering task definition...${NC}"
TASK_REVISION=$(aws ecs register-task-definition \
    --cli-input-json file://task-definition-updated.json \
    --region $AWS_REGION \
    --query 'taskDefinition.revision' \
    --output text)

echo -e "${GREEN}Task definition registered: $TASK_FAMILY:$TASK_REVISION${NC}"

# Check if ECS cluster exists
echo -e "${YELLOW}Checking ECS cluster...${NC}"
aws ecs describe-clusters --clusters $ECS_CLUSTER_NAME --region $AWS_REGION --query 'clusters[0].status' --output text 2>/dev/null | grep -q "ACTIVE"
if [ $? -ne 0 ]; then
    echo -e "${YELLOW}Creating ECS cluster...${NC}"
    aws ecs create-cluster --cluster-name $ECS_CLUSTER_NAME --region $AWS_REGION
fi

# Check if service exists
echo -e "${YELLOW}Checking ECS service...${NC}"
SERVICE_EXISTS=$(aws ecs describe-services \
    --cluster $ECS_CLUSTER_NAME \
    --services $ECS_SERVICE_NAME \
    --region $AWS_REGION \
    --query 'services[0].status' \
    --output text 2>/dev/null)

if [ "$SERVICE_EXISTS" == "ACTIVE" ]; then
    # Update existing service
    echo -e "${YELLOW}Updating ECS service...${NC}"
    aws ecs update-service \
        --cluster $ECS_CLUSTER_NAME \
        --service $ECS_SERVICE_NAME \
        --task-definition $TASK_FAMILY:$TASK_REVISION \
        --region $AWS_REGION \
        --force-new-deployment
    echo -e "${GREEN}Service updated successfully!${NC}"
else
    echo -e "${YELLOW}Service does not exist. Please create it manually or update service-definition.json and run:${NC}"
    echo -e "${YELLOW}aws ecs create-service --cli-input-json file://service-definition.json --cluster $ECS_CLUSTER_NAME --region $AWS_REGION${NC}"
fi

# Clean up temporary file
rm -f task-definition-updated.json

echo -e "${GREEN}Deployment completed successfully!${NC}"
echo -e "${YELLOW}Note: If this is your first deployment, you may need to:${NC}"
echo -e "${YELLOW}1. Create a VPC with subnets${NC}"
echo -e "${YELLOW}2. Create security groups${NC}"
echo -e "${YELLOW}3. Create an Application Load Balancer${NC}"
echo -e "${YELLOW}4. Create IAM roles (ecsTaskExecutionRole and ecsTaskRole)${NC}"
echo -e "${YELLOW}5. Update service-definition.json with your configuration${NC}"
echo -e "${YELLOW}6. Create the ECS service${NC}"

