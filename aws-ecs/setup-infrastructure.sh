#!/bin/bash

# Configuration
AWS_REGION="us-east-1"
VPC_CIDR="10.0.0.0/16"
SUBNET1_CIDR="10.0.1.0/24"
SUBNET2_CIDR="10.0.2.0/24"
APP_NAME="user-registration-app"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${YELLOW}Setting up AWS infrastructure for $APP_NAME...${NC}"

# Create VPC
echo -e "${YELLOW}Creating VPC...${NC}"
VPC_ID=$(aws ec2 create-vpc \
    --cidr-block $VPC_CIDR \
    --region $AWS_REGION \
    --tag-specifications "ResourceType=vpc,Tags=[{Key=Name,Value=$APP_NAME-vpc}]" \
    --query 'Vpc.VpcId' \
    --output text)

echo -e "${GREEN}VPC created: $VPC_ID${NC}"

# Enable DNS hostname
aws ec2 modify-vpc-attribute \
    --vpc-id $VPC_ID \
    --enable-dns-hostnames \
    --region $AWS_REGION

# Create Internet Gateway
echo -e "${YELLOW}Creating Internet Gateway...${NC}"
IGW_ID=$(aws ec2 create-internet-gateway \
    --region $AWS_REGION \
    --tag-specifications "ResourceType=internet-gateway,Tags=[{Key=Name,Value=$APP_NAME-igw}]" \
    --query 'InternetGateway.InternetGatewayId' \
    --output text)

echo -e "${GREEN}Internet Gateway created: $IGW_ID${NC}"

# Attach Internet Gateway to VPC
aws ec2 attach-internet-gateway \
    --vpc-id $VPC_ID \
    --internet-gateway-id $IGW_ID \
    --region $AWS_REGION

# Get availability zones
AZ1=$(aws ec2 describe-availability-zones --region $AWS_REGION --query 'AvailabilityZones[0].ZoneName' --output text)
AZ2=$(aws ec2 describe-availability-zones --region $AWS_REGION --query 'AvailabilityZones[1].ZoneName' --output text)

# Create Subnet 1
echo -e "${YELLOW}Creating Subnet 1...${NC}"
SUBNET1_ID=$(aws ec2 create-subnet \
    --vpc-id $VPC_ID \
    --cidr-block $SUBNET1_CIDR \
    --availability-zone $AZ1 \
    --region $AWS_REGION \
    --tag-specifications "ResourceType=subnet,Tags=[{Key=Name,Value=$APP_NAME-subnet-1}]" \
    --query 'Subnet.SubnetId' \
    --output text)

echo -e "${GREEN}Subnet 1 created: $SUBNET1_ID${NC}"

# Create Subnet 2
echo -e "${YELLOW}Creating Subnet 2...${NC}"
SUBNET2_ID=$(aws ec2 create-subnet \
    --vpc-id $VPC_ID \
    --cidr-block $SUBNET2_CIDR \
    --availability-zone $AZ2 \
    --region $AWS_REGION \
    --tag-specifications "ResourceType=subnet,Tags=[{Key=Name,Value=$APP_NAME-subnet-2}]" \
    --query 'Subnet.SubnetId' \
    --output text)

echo -e "${GREEN}Subnet 2 created: $SUBNET2_ID${NC}"

# Create Route Table
echo -e "${YELLOW}Creating Route Table...${NC}"
ROUTE_TABLE_ID=$(aws ec2 create-route-table \
    --vpc-id $VPC_ID \
    --region $AWS_REGION \
    --tag-specifications "ResourceType=route-table,Tags=[{Key=Name,Value=$APP_NAME-rt}]" \
    --query 'RouteTable.RouteTableId' \
    --output text)

echo -e "${GREEN}Route Table created: $ROUTE_TABLE_ID${NC}"

# Create route to Internet Gateway
aws ec2 create-route \
    --route-table-id $ROUTE_TABLE_ID \
    --destination-cidr-block 0.0.0.0/0 \
    --gateway-id $IGW_ID \
    --region $AWS_REGION

# Associate subnets with route table
aws ec2 associate-route-table \
    --subnet-id $SUBNET1_ID \
    --route-table-id $ROUTE_TABLE_ID \
    --region $AWS_REGION

aws ec2 associate-route-table \
    --subnet-id $SUBNET2_ID \
    --route-table-id $ROUTE_TABLE_ID \
    --region $AWS_REGION

# Create Security Group
echo -e "${YELLOW}Creating Security Group...${NC}"
SG_ID=$(aws ec2 create-security-group \
    --group-name "$APP_NAME-sg" \
    --description "Security group for $APP_NAME" \
    --vpc-id $VPC_ID \
    --region $AWS_REGION \
    --query 'GroupId' \
    --output text)

echo -e "${GREEN}Security Group created: $SG_ID${NC}"

# Add ingress rules
aws ec2 authorize-security-group-ingress \
    --group-id $SG_ID \
    --protocol tcp \
    --port 3000 \
    --cidr 0.0.0.0/0 \
    --region $AWS_REGION

aws ec2 authorize-security-group-ingress \
    --group-id $SG_ID \
    --protocol tcp \
    --port 80 \
    --cidr 0.0.0.0/0 \
    --region $AWS_REGION

# Create Application Load Balancer
echo -e "${YELLOW}Creating Application Load Balancer...${NC}"
ALB_ARN=$(aws elbv2 create-load-balancer \
    --name "$APP_NAME-alb" \
    --subnets $SUBNET1_ID $SUBNET2_ID \
    --security-groups $SG_ID \
    --region $AWS_REGION \
    --query 'LoadBalancers[0].LoadBalancerArn' \
    --output text)

echo -e "${GREEN}ALB created: $ALB_ARN${NC}"

# Create Target Group
echo -e "${YELLOW}Creating Target Group...${NC}"
TG_ARN=$(aws elbv2 create-target-group \
    --name "$APP_NAME-tg" \
    --protocol HTTP \
    --port 3000 \
    --vpc-id $VPC_ID \
    --target-type ip \
    --health-check-enabled \
    --health-check-path /health \
    --health-check-interval-seconds 30 \
    --health-check-timeout-seconds 5 \
    --healthy-threshold-count 2 \
    --unhealthy-threshold-count 3 \
    --region $AWS_REGION \
    --query 'TargetGroups[0].TargetGroupArn' \
    --output text)

echo -e "${GREEN}Target Group created: $TG_ARN${NC}"

# Create Listener
echo -e "${YELLOW}Creating Listener...${NC}"
aws elbv2 create-listener \
    --load-balancer-arn $ALB_ARN \
    --protocol HTTP \
    --port 80 \
    --default-actions Type=forward,TargetGroupArn=$TG_ARN \
    --region $AWS_REGION

# Create IAM roles
echo -e "${YELLOW}Creating IAM roles...${NC}"

# Task Execution Role
cat > task-execution-role-trust-policy.json <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": "ecs-tasks.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
EOF

aws iam create-role \
    --role-name ecsTaskExecutionRole \
    --assume-role-policy-document file://task-execution-role-trust-policy.json \
    --region $AWS_REGION 2>/dev/null || echo "Role already exists"

aws iam attach-role-policy \
    --role-name ecsTaskExecutionRole \
    --policy-arn arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy \
    --region $AWS_REGION 2>/dev/null || true

# Task Role
aws iam create-role \
    --role-name ecsTaskRole \
    --assume-role-policy-document file://task-execution-role-trust-policy.json \
    --region $AWS_REGION 2>/dev/null || echo "Role already exists"

rm task-execution-role-trust-policy.json

# Get AWS Account ID
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

# Save configuration
cat > infrastructure-config.txt <<EOF
AWS Region: $AWS_REGION
AWS Account ID: $AWS_ACCOUNT_ID
VPC ID: $VPC_ID
Subnet 1 ID: $SUBNET1_ID
Subnet 2 ID: $SUBNET2_ID
Security Group ID: $SG_ID
Load Balancer ARN: $ALB_ARN
Target Group ARN: $TG_ARN
EOF

echo -e "${GREEN}Infrastructure setup completed!${NC}"
echo -e "${YELLOW}Configuration saved to infrastructure-config.txt${NC}"
echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo -e "1. Update service-definition.json with the subnet and security group IDs"
echo -e "2. Update service-definition.json with the target group ARN"
echo -e "3. Run deploy.sh to deploy your application"
echo ""
echo -e "${GREEN}ALB DNS Name:${NC}"
aws elbv2 describe-load-balancers \
    --load-balancer-arns $ALB_ARN \
    --region $AWS_REGION \
    --query 'LoadBalancers[0].DNSName' \
    --output text

