# 📘 Manual AWS ECS Deployment Guide

## Complete Step-by-Step Manual Deployment

This guide walks you through deploying your application to AWS ECS **manually** using AWS CLI commands and AWS Console.

---

## Prerequisites

✅ AWS Account created
✅ AWS CLI installed and configured
✅ Docker Desktop running
✅ Docker image built locally (`user-registration-app:latest`)

### Verify Setup

```bash
# Check AWS credentials
aws sts get-caller-identity

# Check Docker
docker images user-registration-app

# Set your region (change if needed)
set AWS_REGION=us-east-1
```

---

## Step 1: Create ECR Repository

### Via AWS CLI:

```bash
# Create the repository
aws ecr create-repository ^
  --repository-name user-registration-app ^
  --region us-east-1

# Expected output: Repository ARN and URI
```

**Save the repositoryUri from the output!** It looks like:
```
123456789012.dkr.ecr.us-east-1.amazonaws.com/user-registration-app
```

### Via AWS Console:

1. Go to **AWS Console** → **Services** → **ECR** (Elastic Container Registry)
2. Click **Create repository**
3. **Repository name**: `user-registration-app`
4. **Image scan settings**: Basic scan (optional)
5. **Encryption**: Default (AES-256)
6. Click **Create repository**
7. **Copy the URI** from the repository details

---

## Step 2: Push Docker Image to ECR

### 2.1: Get Your AWS Account ID

```bash
# Get account ID
aws sts get-caller-identity --query Account --output text

# Save it for later (e.g., 123456789012)
set AWS_ACCOUNT_ID=YOUR_ACCOUNT_ID_HERE
```

### 2.2: Login to ECR

```bash
# Get login password and authenticate Docker
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin %AWS_ACCOUNT_ID%.dkr.ecr.us-east-1.amazonaws.com
```

**Expected output**: `Login Succeeded`

### 2.3: Tag Your Image

```bash
# Tag the local image for ECR
docker tag user-registration-app:latest %AWS_ACCOUNT_ID%.dkr.ecr.us-east-1.amazonaws.com/user-registration-app:latest
```

### 2.4: Push to ECR

```bash
# Push the image
docker push %AWS_ACCOUNT_ID%.dkr.ecr.us-east-1.amazonaws.com/user-registration-app:latest
```

**This will take 2-3 minutes.** You'll see upload progress.

### 2.5: Verify Upload

```bash
# List images in ECR
aws ecr describe-images ^
  --repository-name user-registration-app ^
  --region us-east-1
```

---

## Step 3: Create IAM Roles (If Not Exists)

### 3.1: Create Task Execution Role

**This role allows ECS to pull images and write logs.**

#### Create Trust Policy File:

Create a file named `task-execution-trust-policy.json`:

```json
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
```

#### Create the Role:

```bash
# Create role
aws iam create-role ^
  --role-name ecsTaskExecutionRole ^
  --assume-role-policy-document file://task-execution-trust-policy.json

# Attach AWS managed policy
aws iam attach-role-policy ^
  --role-name ecsTaskExecutionRole ^
  --policy-arn arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy
```

### Via AWS Console (Alternative):

1. Go to **IAM** → **Roles** → **Create role**
2. **Trusted entity**: AWS service
3. **Use case**: Elastic Container Service → Elastic Container Service Task
4. Click **Next**
5. **Permissions**: Select `AmazonECSTaskExecutionRolePolicy`
6. Click **Next**
7. **Role name**: `ecsTaskExecutionRole`
8. Click **Create role**

---

## Step 4: Create CloudWatch Log Group

```bash
# Create log group
aws logs create-log-group ^
  --log-group-name /ecs/user-registration-app ^
  --region us-east-1
```

### Via AWS Console:

1. Go to **CloudWatch** → **Logs** → **Log groups**
2. Click **Create log group**
3. **Log group name**: `/ecs/user-registration-app`
4. Click **Create**

---

## Step 5: Create ECS Cluster

```bash
# Create cluster
aws ecs create-cluster ^
  --cluster-name user-registration-cluster ^
  --region us-east-1
```

### Via AWS Console:

1. Go to **ECS** → **Clusters**
2. Click **Create cluster**
3. **Cluster name**: `user-registration-cluster`
4. **Infrastructure**: AWS Fargate (serverless)
5. Click **Create**

---

## Step 6: Create Task Definition

### 6.1: Create Task Definition JSON

Create a file named `task-definition.json` (replace `YOUR_ACCOUNT_ID`):

```json
{
  "family": "user-registration-app",
  "networkMode": "awsvpc",
  "requiresCompatibilities": ["FARGATE"],
  "cpu": "256",
  "memory": "512",
  "executionRoleArn": "arn:aws:iam::YOUR_ACCOUNT_ID:role/ecsTaskExecutionRole",
  "containerDefinitions": [
    {
      "name": "user-registration-container",
      "image": "YOUR_ACCOUNT_ID.dkr.ecr.us-east-1.amazonaws.com/user-registration-app:latest",
      "essential": true,
      "portMappings": [
        {
          "containerPort": 3000,
          "protocol": "tcp"
        }
      ],
      "environment": [
        {
          "name": "PORT",
          "value": "3000"
        },
        {
          "name": "NODE_ENV",
          "value": "production"
        }
      ],
      "logConfiguration": {
        "logDriver": "awslogs",
        "options": {
          "awslogs-group": "/ecs/user-registration-app",
          "awslogs-region": "us-east-1",
          "awslogs-stream-prefix": "ecs"
        }
      },
      "healthCheck": {
        "command": [
          "CMD-SHELL",
          "wget --no-verbose --tries=1 --spider http://localhost:3000/health || exit 1"
        ],
        "interval": 30,
        "timeout": 5,
        "retries": 3,
        "startPeriod": 60
      }
    }
  ]
}
```

### 6.2: Register Task Definition

```bash
# Register the task definition
aws ecs register-task-definition ^
  --cli-input-json file://task-definition.json ^
  --region us-east-1
```

### Via AWS Console:

1. Go to **ECS** → **Task Definitions**
2. Click **Create new task definition**
3. **Task definition family**: `user-registration-app`
4. **Launch type**: AWS Fargate
5. **Operating system**: Linux/X86_64
6. **CPU**: 0.25 vCPU
7. **Memory**: 0.5 GB
8. **Task execution role**: `ecsTaskExecutionRole`

**Container Details:**
- **Container name**: `user-registration-container`
- **Image URI**: `YOUR_ACCOUNT_ID.dkr.ecr.us-east-1.amazonaws.com/user-registration-app:latest`
- **Port mappings**: Container port `3000`, Protocol `TCP`

**Environment variables:**
- `PORT` = `3000`
- `NODE_ENV` = `production`

**Logging:**
- **Log driver**: awslogs
- **Log group**: `/ecs/user-registration-app`
- **Region**: `us-east-1`
- **Stream prefix**: `ecs`

9. Click **Create**

---

## Step 7: Set Up Networking

### 7.1: Get Default VPC

```bash
# Get default VPC ID
aws ec2 describe-vpcs ^
  --filters "Name=isDefault,Values=true" ^
  --query "Vpcs[0].VpcId" ^
  --output text ^
  --region us-east-1

# Save this (e.g., vpc-abc123)
set VPC_ID=YOUR_VPC_ID
```

### 7.2: Get Subnet

```bash
# Get a public subnet from default VPC
aws ec2 describe-subnets ^
  --filters "Name=vpc-id,Values=%VPC_ID%" ^
  --query "Subnets[0].SubnetId" ^
  --output text ^
  --region us-east-1

# Save this (e.g., subnet-xyz789)
set SUBNET_ID=YOUR_SUBNET_ID
```

### 7.3: Create Security Group

```bash
# Create security group
aws ec2 create-security-group ^
  --group-name user-registration-sg ^
  --description "Security group for user registration app" ^
  --vpc-id %VPC_ID% ^
  --region us-east-1

# Save the GroupId from output
set SG_ID=YOUR_SECURITY_GROUP_ID
```

### 7.4: Add Inbound Rule (Allow Port 3000)

```bash
# Allow port 3000 from anywhere
aws ec2 authorize-security-group-ingress ^
  --group-id %SG_ID% ^
  --protocol tcp ^
  --port 3000 ^
  --cidr 0.0.0.0/0 ^
  --region us-east-1
```

### Via AWS Console:

1. Go to **EC2** → **Security Groups**
2. Click **Create security group**
3. **Security group name**: `user-registration-sg`
4. **Description**: `Security group for user registration app`
5. **VPC**: Select your default VPC
6. **Inbound rules**:
   - Click **Add rule**
   - **Type**: Custom TCP
   - **Port range**: `3000`
   - **Source**: `0.0.0.0/0` (Anywhere IPv4)
7. Click **Create security group**
8. **Copy the Security Group ID**

---

## Step 8: Run Your Task

### 8.1: Run Task Command

```bash
# Run the task (replace VPC_ID, SUBNET_ID, SG_ID)
aws ecs run-task ^
  --cluster user-registration-cluster ^
  --launch-type FARGATE ^
  --task-definition user-registration-app ^
  --network-configuration "awsvpcConfiguration={subnets=[YOUR_SUBNET_ID],securityGroups=[YOUR_SG_ID],assignPublicIp=ENABLED}" ^
  --region us-east-1
```

**Example with actual values:**
```bash
aws ecs run-task ^
  --cluster user-registration-cluster ^
  --launch-type FARGATE ^
  --task-definition user-registration-app ^
  --network-configuration "awsvpcConfiguration={subnets=[subnet-abc123],securityGroups=[sg-xyz789],assignPublicIp=ENABLED}" ^
  --region us-east-1
```

### Via AWS Console:

1. Go to **ECS** → **Clusters** → `user-registration-cluster`
2. Click **Tasks** tab
3. Click **Run new task**
4. **Compute options**: Launch type
5. **Launch type**: FARGATE
6. **Platform version**: LATEST
7. **Task definition**: `user-registration-app` (latest revision)
8. **Desired tasks**: 1

**Networking:**
- **VPC**: Select your default VPC
- **Subnets**: Select one public subnet
- **Security group**: Select `user-registration-sg`
- **Public IP**: ENABLED (turn on)

9. Click **Create**

---

## Step 9: Get Public IP and Access Your App

### 9.1: List Running Tasks

```bash
# List tasks
aws ecs list-tasks ^
  --cluster user-registration-cluster ^
  --region us-east-1
```

Copy the task ARN from the output.

### 9.2: Get Task Details

```bash
# Get task details (replace TASK_ARN)
aws ecs describe-tasks ^
  --cluster user-registration-cluster ^
  --tasks YOUR_TASK_ARN ^
  --region us-east-1
```

Look for the `networkInterfaceId` in the output.

### 9.3: Get Public IP

```bash
# Get public IP (replace ENI_ID)
aws ec2 describe-network-interfaces ^
  --network-interface-ids YOUR_ENI_ID ^
  --query "NetworkInterfaces[0].Association.PublicIp" ^
  --output text ^
  --region us-east-1
```

### Via AWS Console:

1. Go to **ECS** → **Clusters** → `user-registration-cluster`
2. Click **Tasks** tab
3. Click on your running task
4. Look for **Public IP** in the **Network** section
5. Copy the IP address

---

## Step 10: Access Your Application

```
http://YOUR_PUBLIC_IP:3000
```

### Test Endpoints:

```bash
# Health check
curl http://YOUR_PUBLIC_IP:3000/health

# Get users
curl http://YOUR_PUBLIC_IP:3000/api/users

# Create user
curl -X POST http://YOUR_PUBLIC_IP:3000/api/users ^
  -H "Content-Type: application/json" ^
  -d "{\"username\":\"testuser\",\"firstname\":\"Test\",\"lastname\":\"User\"}"
```

---

## Step 11: View Logs

### Via CLI:

```bash
# Tail logs (live)
aws logs tail /ecs/user-registration-app ^
  --follow ^
  --region us-east-1
```

### Via Console:

1. Go to **CloudWatch** → **Logs** → **Log groups**
2. Click `/ecs/user-registration-app`
3. Click on the latest log stream
4. View your application logs

---

## Step 12: Stop the Task (Save Money!)

### Via CLI:

```bash
# Stop task (replace TASK_ID)
aws ecs stop-task ^
  --cluster user-registration-cluster ^
  --task YOUR_TASK_ID ^
  --region us-east-1
```

### Via Console:

1. Go to **ECS** → **Clusters** → `user-registration-cluster`
2. Click **Tasks** tab
3. Select your running task
4. Click **Stop** → **Stop selected**

---

## Quick Reference Commands

### One-Line Commands with Variables

```bash
# Set your account ID and region
set AWS_ACCOUNT_ID=123456789012
set AWS_REGION=us-east-1

# Get VPC ID
for /f %i in ('aws ec2 describe-vpcs --filters "Name=isDefault,Values=true" --query "Vpcs[0].VpcId" --output text --region %AWS_REGION%') do set VPC_ID=%i

# Get Subnet ID
for /f %i in ('aws ec2 describe-subnets --filters "Name=vpc-id,Values=%VPC_ID%" --query "Subnets[0].SubnetId" --output text --region %AWS_REGION%') do set SUBNET_ID=%i

# List running tasks
aws ecs list-tasks --cluster user-registration-cluster --region %AWS_REGION%

# Get task public IP (replace TASK_ARN)
aws ecs describe-tasks --cluster user-registration-cluster --tasks TASK_ARN --region %AWS_REGION% --query "tasks[0].attachments[0].details[?name=='networkInterfaceId'].value" --output text
```

---

## Troubleshooting

### Task Not Starting

1. Check task status:
```bash
aws ecs describe-tasks --cluster user-registration-cluster --tasks TASK_ARN --region us-east-1
```

2. Look for `stoppedReason` or `lastStatus`

3. Common issues:
   - IAM role permissions
   - Image not found in ECR
   - Insufficient memory/CPU
   - Network configuration errors

### Can't Access via Public IP

1. **Security Group**: Verify port 3000 is open
2. **Public IP**: Verify `assignPublicIp=ENABLED`
3. **Task Status**: Ensure task is `RUNNING`
4. **Health Check**: Wait 1-2 minutes for startup

### Task Keeps Stopping

1. Check CloudWatch logs
2. Verify health check endpoint works
3. Check resource limits (CPU/memory)
4. Verify image works locally first

---

## Cost Monitoring

### View Current Costs:

1. Go to **AWS Console** → **Billing Dashboard**
2. Click **Cost Explorer**
3. Filter by service: **ECS**, **ECR**, **CloudWatch**

### Estimated Costs:

- **Fargate Task**: $0.012/hour (~$8.64/month if 24/7)
- **ECR Storage**: $0.10/GB-month (~$0.02 for this app)
- **Data Transfer**: First 100GB/month free
- **CloudWatch Logs**: $0.50/GB ingested

**Total for testing**: < $10/month

---

## Cleanup Instructions

### Delete Everything:

```bash
# 1. Stop all tasks
aws ecs list-tasks --cluster user-registration-cluster --region us-east-1
aws ecs stop-task --cluster user-registration-cluster --task TASK_ID --region us-east-1

# 2. Delete cluster
aws ecs delete-cluster --cluster user-registration-cluster --region us-east-1

# 3. Delete ECR repository
aws ecr delete-repository --repository-name user-registration-app --force --region us-east-1

# 4. Delete security group
aws ec2 delete-security-group --group-id YOUR_SG_ID --region us-east-1

# 5. Delete CloudWatch log group
aws logs delete-log-group --log-group-name /ecs/user-registration-app --region us-east-1

# 6. Delete IAM role (optional)
aws iam detach-role-policy --role-name ecsTaskExecutionRole --policy-arn arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy
aws iam delete-role --role-name ecsTaskExecutionRole
```

---

## Summary Checklist

- [x] Created ECR repository
- [x] Pushed Docker image to ECR
- [x] Created IAM execution role
- [x] Created CloudWatch log group
- [x] Created ECS cluster
- [x] Registered task definition
- [x] Created security group
- [x] Ran task with public IP
- [x] Accessed application via browser
- [x] Verified logs in CloudWatch

---

## Next Steps

✅ **Testing**: Run JMeter performance tests against your public IP
✅ **Monitoring**: Set up CloudWatch alarms
✅ **Scaling**: Learn about ECS Services for auto-scaling
✅ **Production**: Add Application Load Balancer for fixed URL
✅ **Database**: Consider adding RDS or DynamoDB

---

**Congratulations! Your application is now running on AWS ECS! 🎉**

