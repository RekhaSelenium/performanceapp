#!/bin/bash

# =========================================
# MINIMAL AWS ECS DEPLOYMENT
# No VPC, No Load Balancer - Just ECS!
# =========================================

# Configuration
AWS_REGION="us-east-1"
ECR_REPOSITORY_NAME="user-registration-app"
ECS_CLUSTER_NAME="user-registration-cluster"
TASK_FAMILY="user-registration-app"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${YELLOW}Starting MINIMAL ECS Deployment...${NC}"
echo ""

# Get AWS Account ID
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
if [ -z "$AWS_ACCOUNT_ID" ]; then
    echo "Error: Unable to get AWS Account ID"
    exit 1
fi

echo -e "${GREEN}AWS Account ID: $AWS_ACCOUNT_ID${NC}"
echo -e "${GREEN}Region: $AWS_REGION${NC}"
echo ""

# Step 1: Create ECR Repository
echo -e "${YELLOW}[1/8] Creating ECR repository...${NC}"
aws ecr describe-repositories --repository-names $ECR_REPOSITORY_NAME --region $AWS_REGION 2>/dev/null || \
aws ecr create-repository --repository-name $ECR_REPOSITORY_NAME --region $AWS_REGION

# Step 2: Build and Push Docker Image
echo -e "${YELLOW}[2/8] Building Docker image...${NC}"
cd ..
docker build -t $ECR_REPOSITORY_NAME:latest .

echo -e "${YELLOW}[3/8] Logging into ECR...${NC}"
aws ecr get-login-password --region $AWS_REGION | docker login --username AWS --password-stdin $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com

echo -e "${YELLOW}[4/8] Pushing image to ECR...${NC}"
docker tag $ECR_REPOSITORY_NAME:latest $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$ECR_REPOSITORY_NAME:latest
docker push $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$ECR_REPOSITORY_NAME:latest

cd aws-ecs

# Step 3: Create ECS Cluster
echo -e "${YELLOW}[5/8] Creating ECS cluster...${NC}"
aws ecs create-cluster --cluster-name $ECS_CLUSTER_NAME --region $AWS_REGION 2>/dev/null || echo "Cluster already exists"

# Step 4: Create CloudWatch Log Group
echo -e "${YELLOW}[6/8] Creating CloudWatch Log Group...${NC}"
aws logs create-log-group --log-group-name /ecs/user-registration-app --region $AWS_REGION 2>/dev/null || echo "Log group already exists"

# Step 5: Register Task Definition
echo -e "${YELLOW}[7/8] Registering task definition...${NC}"
cat > minimal-task-definition.json <<EOF
{
  "family": "$TASK_FAMILY",
  "networkMode": "awsvpc",
  "requiresCompatibilities": ["FARGATE"],
  "cpu": "256",
  "memory": "512",
  "executionRoleArn": "arn:aws:iam::$AWS_ACCOUNT_ID:role/ecsTaskExecutionRole",
  "containerDefinitions": [
    {
      "name": "user-registration-container",
      "image": "$AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$ECR_REPOSITORY_NAME:latest",
      "essential": true,
      "portMappings": [
        {
          "containerPort": 3000,
          "protocol": "tcp"
        }
      ],
      "logConfiguration": {
        "logDriver": "awslogs",
        "options": {
          "awslogs-group": "/ecs/user-registration-app",
          "awslogs-region": "$AWS_REGION",
          "awslogs-stream-prefix": "ecs"
        }
      }
    }
  ]
}
EOF

aws ecs register-task-definition --cli-input-json file://minimal-task-definition.json --region $AWS_REGION

# Step 6: Get Default VPC and Subnets
echo -e "${YELLOW}[8/8] Getting default VPC configuration...${NC}"
DEFAULT_VPC=$(aws ec2 describe-vpcs --filters "Name=isDefault,Values=true" --query 'Vpcs[0].VpcId' --output text --region $AWS_REGION)
DEFAULT_SUBNETS=$(aws ec2 describe-subnets --filters "Name=vpc-id,Values=$DEFAULT_VPC" --query 'Subnets[*].SubnetId' --output text --region $AWS_REGION | tr '\t' ',')
FIRST_SUBNET=$(echo $DEFAULT_SUBNETS | cut -d',' -f1)

echo -e "${GREEN}Default VPC: $DEFAULT_VPC${NC}"
echo -e "${GREEN}Using Subnet: $FIRST_SUBNET${NC}"

# Create or get security group
SG_NAME="user-registration-minimal-sg"
SG_ID=$(aws ec2 describe-security-groups --filters "Name=group-name,Values=$SG_NAME" "Name=vpc-id,Values=$DEFAULT_VPC" --query 'SecurityGroups[0].GroupId' --output text --region $AWS_REGION 2>/dev/null)

if [ "$SG_ID" == "None" ] || [ -z "$SG_ID" ]; then
    echo -e "${YELLOW}Creating security group...${NC}"
    SG_ID=$(aws ec2 create-security-group \
        --group-name $SG_NAME \
        --description "Security group for user registration app" \
        --vpc-id $DEFAULT_VPC \
        --region $AWS_REGION \
        --query 'GroupId' \
        --output text)
    
    # Allow port 3000 from anywhere
    aws ec2 authorize-security-group-ingress \
        --group-id $SG_ID \
        --protocol tcp \
        --port 3000 \
        --cidr 0.0.0.0/0 \
        --region $AWS_REGION
fi

echo -e "${GREEN}Security Group: $SG_ID${NC}"
echo ""

# Save configuration
cat > minimal-config.txt <<EOF
AWS_ACCOUNT_ID=$AWS_ACCOUNT_ID
AWS_REGION=$AWS_REGION
DEFAULT_VPC=$DEFAULT_VPC
SUBNET=$FIRST_SUBNET
SECURITY_GROUP=$SG_ID
ECS_CLUSTER=$ECS_CLUSTER_NAME
TASK_FAMILY=$TASK_FAMILY
EOF

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Deployment Complete!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}To run your task, use this command:${NC}"
echo ""
echo "aws ecs run-task \\"
echo "  --cluster $ECS_CLUSTER_NAME \\"
echo "  --launch-type FARGATE \\"
echo "  --task-definition $TASK_FAMILY \\"
echo "  --network-configuration \"awsvpcConfiguration={subnets=[$FIRST_SUBNET],securityGroups=[$SG_ID],assignPublicIp=ENABLED}\" \\"
echo "  --region $AWS_REGION"
echo ""
echo -e "${YELLOW}Or use the helper script:${NC}"
echo "./run-task.sh"
echo ""
echo "Configuration saved to: minimal-config.txt"

# Clean up temp file
rm -f minimal-task-definition.json

