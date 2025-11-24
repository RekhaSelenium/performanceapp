@echo off
REM =========================================
REM MINIMAL AWS ECS DEPLOYMENT (Windows)
REM =========================================

echo Starting MINIMAL ECS Deployment...
echo.

REM Configuration
set AWS_REGION=us-east-1
set ECR_REPOSITORY_NAME=user-registration-app
set ECS_CLUSTER_NAME=user-registration-cluster
set TASK_FAMILY=user-registration-app

REM Get AWS Account ID
for /f "tokens=*" %%i in ('aws sts get-caller-identity --query Account --output text') do set AWS_ACCOUNT_ID=%%i

if "%AWS_ACCOUNT_ID%"=="" (
    echo Error: Unable to get AWS Account ID
    pause
    exit /b 1
)

echo AWS Account ID: %AWS_ACCOUNT_ID%
echo Region: %AWS_REGION%
echo.

REM Step 1: Create ECR Repository
echo [1/8] Creating ECR repository...
aws ecr describe-repositories --repository-names %ECR_REPOSITORY_NAME% --region %AWS_REGION% 2>nul || aws ecr create-repository --repository-name %ECR_REPOSITORY_NAME% --region %AWS_REGION%

REM Step 2: Build Docker Image
echo [2/8] Building Docker image...
cd ..
docker build -t %ECR_REPOSITORY_NAME%:latest .

REM Step 3: Login to ECR
echo [3/8] Logging into ECR...
for /f "tokens=*" %%i in ('aws ecr get-login-password --region %AWS_REGION%') do set ECR_PASSWORD=%%i
echo %ECR_PASSWORD% | docker login --username AWS --password-stdin %AWS_ACCOUNT_ID%.dkr.ecr.%AWS_REGION%.amazonaws.com

REM Step 4: Push Image
echo [4/8] Pushing image to ECR...
docker tag %ECR_REPOSITORY_NAME%:latest %AWS_ACCOUNT_ID%.dkr.ecr.%AWS_REGION%.amazonaws.com/%ECR_REPOSITORY_NAME%:latest
docker push %AWS_ACCOUNT_ID%.dkr.ecr.%AWS_REGION%.amazonaws.com/%ECR_REPOSITORY_NAME%:latest

cd aws-ecs

REM Step 5: Create ECS Cluster
echo [5/8] Creating ECS cluster...
aws ecs create-cluster --cluster-name %ECS_CLUSTER_NAME% --region %AWS_REGION% 2>nul

REM Step 6: Create CloudWatch Log Group
echo [6/8] Creating CloudWatch Log Group...
aws logs create-log-group --log-group-name /ecs/user-registration-app --region %AWS_REGION% 2>nul

REM Step 7: Register Task Definition
echo [7/8] Registering task definition...
(
echo {
echo   "family": "%TASK_FAMILY%",
echo   "networkMode": "awsvpc",
echo   "requiresCompatibilities": ["FARGATE"],
echo   "cpu": "256",
echo   "memory": "512",
echo   "executionRoleArn": "arn:aws:iam::%AWS_ACCOUNT_ID%:role/ecsTaskExecutionRole",
echo   "containerDefinitions": [
echo     {
echo       "name": "user-registration-container",
echo       "image": "%AWS_ACCOUNT_ID%.dkr.ecr.%AWS_REGION%.amazonaws.com/%ECR_REPOSITORY_NAME%:latest",
echo       "essential": true,
echo       "portMappings": [
echo         {
echo           "containerPort": 3000,
echo           "protocol": "tcp"
echo         }
echo       ],
echo       "logConfiguration": {
echo         "logDriver": "awslogs",
echo         "options": {
echo           "awslogs-group": "/ecs/user-registration-app",
echo           "awslogs-region": "%AWS_REGION%",
echo           "awslogs-stream-prefix": "ecs"
echo         }
echo       }
echo     }
echo   ]
echo }
) > minimal-task-definition.json

aws ecs register-task-definition --cli-input-json file://minimal-task-definition.json --region %AWS_REGION%

REM Step 8: Get Default VPC
echo [8/8] Getting default VPC configuration...
for /f "tokens=*" %%i in ('aws ec2 describe-vpcs --filters "Name=isDefault,Values=true" --query "Vpcs[0].VpcId" --output text --region %AWS_REGION%') do set DEFAULT_VPC=%%i
for /f "tokens=*" %%i in ('aws ec2 describe-subnets --filters "Name=vpc-id,Values=%DEFAULT_VPC%" --query "Subnets[0].SubnetId" --output text --region %AWS_REGION%') do set FIRST_SUBNET=%%i

echo Default VPC: %DEFAULT_VPC%
echo Using Subnet: %FIRST_SUBNET%

REM Create Security Group
set SG_NAME=user-registration-minimal-sg
for /f "tokens=*" %%i in ('aws ec2 describe-security-groups --filters "Name=group-name,Values=%SG_NAME%" "Name=vpc-id,Values=%DEFAULT_VPC%" --query "SecurityGroups[0].GroupId" --output text --region %AWS_REGION% 2^>nul') do set SG_ID=%%i

if "%SG_ID%"=="None" (
    echo Creating security group...
    for /f "tokens=*" %%i in ('aws ec2 create-security-group --group-name %SG_NAME% --description "Security group for user registration app" --vpc-id %DEFAULT_VPC% --region %AWS_REGION% --query "GroupId" --output text') do set SG_ID=%%i
    
    aws ec2 authorize-security-group-ingress --group-id %SG_ID% --protocol tcp --port 3000 --cidr 0.0.0.0/0 --region %AWS_REGION%
)

echo Security Group: %SG_ID%
echo.

REM Save Configuration
(
echo AWS_ACCOUNT_ID=%AWS_ACCOUNT_ID%
echo AWS_REGION=%AWS_REGION%
echo DEFAULT_VPC=%DEFAULT_VPC%
echo SUBNET=%FIRST_SUBNET%
echo SECURITY_GROUP=%SG_ID%
echo ECS_CLUSTER=%ECS_CLUSTER_NAME%
echo TASK_FAMILY=%TASK_FAMILY%
) > minimal-config.txt

echo ========================================
echo Deployment Complete!
echo ========================================
echo.
echo To run your task, use: run-task.bat
echo Configuration saved to: minimal-config.txt
echo.

del minimal-task-definition.json 2>nul

pause

