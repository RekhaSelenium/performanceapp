# 🌐 AWS Console Deployment Guide (No CLI Required)

## Complete Visual Deployment Using AWS Web Console

This guide walks you through deploying your application using **only the AWS Console** - no command line tools needed except Docker!

---

## ✅ Prerequisites

- AWS Account with login access
- Docker Desktop running
- Docker image built: `user-registration-app:latest`

---

## 📋 Deployment Overview

```
Step 1: Create ECR Repository (5 min)
Step 2: Push Image to ECR (10 min)
Step 3: Create ECS Cluster (2 min)
Step 4: Create Task Definition (5 min)
Step 5: Configure Security Group (3 min)
Step 6: Run Task (2 min)
Step 7: Get Public IP & Access App (1 min)
```

**Total Time**: ~30 minutes

---

## Step 1: Create ECR Repository

### 1.1 Open ECR Service
1. Login to **AWS Console**: https://console.aws.amazon.com/
2. In the search bar at top, type **"ECR"**
3. Click **"Elastic Container Registry"**

### 1.2 Create Repository
1. Click **"Get Started"** or **"Create repository"** button
2. **Visibility settings**: Private
3. **Repository name**: `user-registration-app`
4. **Tag immutability**: Disabled (default)
5. **Scan on push**: Basic scan (optional)
6. **KMS encryption**: Disabled (default - uses AES-256)
7. Click **"Create repository"**

### 1.3 Save Repository Information
You'll see your repository listed. **Copy and save these**:
- **Repository URI**: `098238485267.dkr.ecr.us-east-1.amazonaws.com/user-registration-app`
- **Region**: `us-east-1` (or your chosen region)

---

## Step 2: Push Docker Image to ECR

Since you don't have AWS CLI, we'll use the **ECR console to get the exact commands** you need.

### 2.1 Get Push Commands
1. In ECR console, find your **user-registration-app** repository
2. **Select** the repository (checkbox)
3. Click **"View push commands"** button at the top
4. A modal will appear with **4 commands**

### 2.2 Authentication (Command 1)

The first command authenticates Docker with ECR. Since you don't have AWS CLI, we'll use an alternative method:

#### Option A: Get Temporary Password from Console

1. In ECR, click your repository name
2. Click **"View push commands"**
3. You'll see a command like:
   ```
   aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin 098238485267.dkr.ecr.us-east-1.amazonaws.com
   ```

#### Option B: Use AWS Console Token (Simpler)

We'll skip direct Docker login and use ECR's built-in push capability later. For now, note that you'll need valid AWS credentials.

**Alternative**: Install AWS CLI just for this step:
```powershell
# Download and install AWS CLI v2
# URL: https://awscli.amazonaws.com/AWSCLIV2.msi
# Then run in PowerShell:
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin 098238485267.dkr.ecr.us-east-1.amazonaws.com
```

### 2.3 Tag Your Image (Command 3)

Open PowerShell in your project directory:

```powershell
docker tag user-registration-app:latest 098238485267.dkr.ecr.us-east-1.amazonaws.com/user-registration-app:latest
```

Verify the tag:
```powershell
docker images
```

You should see both:
- `user-registration-app:latest`
- `098238485267.dkr.ecr.us-east-1.amazonaws.com/user-registration-app:latest`

### 2.4 Push Image (Command 4)

**Note**: For this step, you'll need AWS CLI for authentication. Here's the quickest path:

#### Quick AWS CLI Setup:
1. Download AWS CLI: https://awscli.amazonaws.com/AWSCLIV2.msi
2. Install it (takes 2 minutes)
3. Open **new** PowerShell window
4. Run:
   ```powershell
   aws configure
   ```
   Enter your AWS credentials:
   - **Access Key ID**: (from IAM user)
   - **Secret Access Key**: (from IAM user)  
   - **Region**: `us-east-1`
   - **Output format**: `json`

5. Login to ECR:
   ```powershell
   aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin 098238485267.dkr.ecr.us-east-1.amazonaws.com
   ```

6. Push the image:
   ```powershell
   docker push 098238485267.dkr.ecr.us-east-1.amazonaws.com/user-registration-app:latest
   ```

### 2.5 Verify Upload

Back in ECR Console:
1. Click on your **user-registration-app** repository
2. You should see your image with tag **"latest"**
3. Note the **Image URI** - you'll need this later

---

## Step 3: Create ECS Cluster

### 3.1 Open ECS Service
1. In AWS Console search bar, type **"ECS"**
2. Click **"Elastic Container Service"**

### 3.2 Create Cluster
1. In the left sidebar, click **"Clusters"**
2. Click **"Create cluster"** button
3. **Cluster name**: `user-registration-cluster`
4. **Infrastructure**: Leave as default (AWS Fargate serverless)
5. **Monitoring**: CloudWatch Container Insights (optional, costs extra)
6. Click **"Create"**

Your cluster will be created in seconds!

---

## Step 4: Create Task Definition

### 4.1 Start Task Definition
1. In ECS console left sidebar, click **"Task definitions"**
2. Click **"Create new task definition"** (with dropdown)
3. Click **"Create new task definition"** (in dropdown)

### 4.2 Configure Task Definition - Infrastructure

**Task definition family**: `user-registration-app`

**Infrastructure requirements**:
- **Launch type**: AWS Fargate
- **Operating system/Architecture**: Linux/X86_64
- **Network mode**: awsvpc (default for Fargate)
- **Task size**:
  - **CPU**: 0.25 vCPU
  - **Memory**: 0.5 GB (512 MB)

**Task execution role**:
- Click dropdown and select **"Create new role"**
- Or if you created it manually: **"ecsTaskExecutionRole"**

**Task role**: None (leave empty)

### 4.3 Configure Container

Scroll down to **Container - 1** section:

**Basic Configuration**:
- **Container name**: `user-registration-container`
- **Image URI**: `098238485267.dkr.ecr.us-east-1.amazonaws.com/user-registration-app:latest`
  (Paste the URI from your ECR repository)
- **Essential container**: Yes (checked)

**Port mappings**:
- Click **"Add port mapping"**
- **Container port**: `3000`
- **Protocol**: TCP
- **Port name**: `user-registration-3000-tcp` (auto-filled)
- **App protocol**: HTTP

**Environment variables** (Optional but recommended):
- Click **"Add environment variable"**
- Add these:
  - Key: `PORT`, Value: `3000`
  - Key: `NODE_ENV`, Value: `production`

**Resource allocation limits** (Optional):
- Leave as default or specify:
- **CPU**: 0.25
- **Memory hard limit**: 512 MB

### 4.4 Configure Logging

Scroll to **Logging** section:

- **Log driver**: awslogs (default)
- Check **"Auto-configure CloudWatch Logs"**
- Or manually configure:
  - **awslogs-group**: `/ecs/user-registration-app`
  - **awslogs-region**: `us-east-1`
  - **awslogs-stream-prefix**: `ecs`
  - **awslogs-create-group**: `true`

### 4.5 Health Check (Optional but recommended)

Scroll to **Health check** section:

- **Command**: `CMD-SHELL, wget --no-verbose --tries=1 --spider http://localhost:3000/health || exit 1`
- **Interval**: 30 seconds
- **Timeout**: 5 seconds  
- **Start period**: 60 seconds
- **Retries**: 3

### 4.6 Create Task Definition

1. Review all settings
2. Click **"Create"** button at bottom
3. You'll see a success message
4. Your task definition is now registered as **revision 1**

---

## Step 5: Configure Security Group

### 5.1 Open EC2 Console
1. In AWS Console search bar, type **"EC2"**
2. Click **"EC2"**

### 5.2 Find Default VPC
1. In left sidebar, scroll to **"Network & Security"**
2. Click **"Security Groups"**
3. Note your **default VPC** at the top (e.g., vpc-abc123)

### 5.3 Create Security Group
1. Click **"Create security group"** button
2. **Security group name**: `user-registration-sg`
3. **Description**: `Security group for user registration app`
4. **VPC**: Select your **default VPC**

### 5.4 Add Inbound Rule
Scroll to **Inbound rules** section:
1. Click **"Add rule"**
2. **Type**: Custom TCP
3. **Port range**: `3000`
4. **Source**: Anywhere-IPv4 (`0.0.0.0/0`)
5. **Description**: `Allow HTTP traffic on port 3000`

### 5.5 Create Security Group
1. Leave **Outbound rules** as default (allows all)
2. Click **"Create security group"** at bottom
3. **Copy the Security Group ID** (e.g., sg-xyz789)

---

## Step 6: Run Your Task

### 6.1 Go to ECS Cluster
1. Back in **ECS Console**
2. Click **"Clusters"** in left sidebar
3. Click your cluster: **"user-registration-cluster"**

### 6.2 Run New Task
1. Click **"Tasks"** tab
2. Click **"Run new task"** button

### 6.3 Configure Task - Environment

**Compute configuration**:
- **Compute options**: Launch type
- **Launch type**: FARGATE
- **Platform version**: LATEST

### 6.4 Configure Task - Deployment

**Application type**: Task

**Task definition**:
- **Family**: `user-registration-app`
- **Revision**: LATEST (or select revision 1)

**Desired tasks**: `1`

### 6.5 Configure Networking

**VPC**: Select your **default VPC**

**Subnets**: 
- Select **at least one public subnet**
- Choose any availability zone

**Security group**:
- Click **"Select existing security group"**
- **Remove the default security group** (click X)
- **Select**: `user-registration-sg` (the one you created)

**Public IP**: **ENABLED** (Turn this ON!) ⚠️ Important!

### 6.6 Create Task
1. Review all settings
2. Scroll to bottom
3. Click **"Create"** button

You'll be redirected to the tasks view. Wait 30-60 seconds for the task to start.

---

## Step 7: Get Public IP & Access Your App

### 7.1 View Task Details
1. In your cluster's **Tasks** tab
2. You'll see your task with status "PROVISIONING" → "PENDING" → "RUNNING"
3. **Refresh** the page every 10-15 seconds
4. Once status is **"RUNNING"**, click on the **Task ID**

### 7.2 Get Public IP
In the task details page:

1. Scroll to **Configuration** section
2. Look for **Networking** subsection
3. Find **Public IP**: `54.123.45.67` (example)
4. **Copy this IP address**

### 7.3 Access Your Application

Open your web browser and go to:
```
http://YOUR_PUBLIC_IP:3000
```

Example:
```
http://54.123.45.67:3000
```

**You should see your user registration application!** 🎉

### 7.4 Test the API

**Health Check**:
```
http://54.123.45.67:3000/health
```

**Get Users**:
```
http://54.123.45.67:3000/api/users
```

**Create a User**:
Use Postman or your browser's UI form!

---

## Step 8: View Logs

### 8.1 Open CloudWatch
1. In AWS Console, search for **"CloudWatch"**
2. In left sidebar, click **"Logs"** → **"Log groups"**
3. Find and click: `/ecs/user-registration-app`

### 8.2 View Application Logs
1. Click on the latest **log stream**
2. You'll see your application logs
3. Look for: "Server is running on port 3000"

---

## Step 9: Stop Task (Save Money!)

### When You're Done Testing:

1. Go to **ECS** → **Clusters** → **user-registration-cluster**
2. Click **Tasks** tab
3. **Check the box** next to your running task
4. Click **"Stop"** button
5. Confirm by clicking **"Stop"** again

**Your task will stop and billing will pause!**

---

## 💰 Cost Summary

**While Running**:
- Fargate task: ~$0.012/hour
- Data transfer: Minimal for testing
- CloudWatch logs: < $1/month

**Daily Testing Cost**: ~$0.30 if run 24 hours

**Remember to STOP tasks when not using!**

---

## 🎯 Quick Reference

### Your Configuration Values:
```
AWS Account ID: 098238485267
Region: us-east-1
ECR Repository: user-registration-app
ECR URI: 098238485267.dkr.ecr.us-east-1.amazonaws.com/user-registration-app:latest
ECS Cluster: user-registration-cluster
Task Definition: user-registration-app
Security Group: user-registration-sg
Container Port: 3000
```

### Access URLs:
```
Application: http://YOUR_PUBLIC_IP:3000
Health Check: http://YOUR_PUBLIC_IP:3000/health
API: http://YOUR_PUBLIC_IP:3000/api/users
```

---

## 🔄 Update Your Application

### To deploy code changes:

1. **Build new Docker image locally**:
   ```powershell
   docker build -t user-registration-app:latest .
   ```

2. **Tag for ECR**:
   ```powershell
   docker tag user-registration-app:latest 098238485267.dkr.ecr.us-east-1.amazonaws.com/user-registration-app:latest
   ```

3. **Push to ECR** (requires AWS CLI):
   ```powershell
   aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin 098238485267.dkr.ecr.us-east-1.amazonaws.com
   docker push 098238485267.dkr.ecr.us-east-1.amazonaws.com/user-registration-app:latest
   ```

4. **Stop old task** (via Console)

5. **Run new task** (via Console) - it will use the updated image

---

## 🧹 Cleanup (Delete Everything)

### When You're Completely Done:

**1. Stop All Tasks**:
- ECS → Clusters → user-registration-cluster → Tasks → Stop all

**2. Delete Cluster**:
- ECS → Clusters → user-registration-cluster → Delete cluster

**3. Delete Task Definition**:
- ECS → Task definitions → user-registration-app → Deregister all revisions

**4. Delete ECR Repository**:
- ECR → Repositories → user-registration-app → Delete

**5. Delete Security Group**:
- EC2 → Security Groups → user-registration-sg → Delete

**6. Delete CloudWatch Logs**:
- CloudWatch → Log groups → /ecs/user-registration-app → Delete

---

## ❓ Troubleshooting

### Task Keeps Stopping

**Check CloudWatch Logs**:
- Look for error messages in `/ecs/user-registration-app`

**Common Issues**:
- Image not found → Verify ECR URI in task definition
- Health check failing → Check application is listening on port 3000
- Out of memory → Increase memory in task definition

### Can't Access via Public IP

**Checklist**:
- ✅ Task status is "RUNNING"
- ✅ Public IP is enabled in networking
- ✅ Security group allows port 3000
- ✅ Using correct IP and port (http://IP:3000)
- ✅ Wait 1-2 minutes after task starts

### "No Public IP" Shown

**Fix**:
- Stop the task
- Run new task
- Make sure **"Public IP"** is set to **"ENABLED"**
- Verify subnet is public (has route to internet gateway)

---

## 🎉 Success Checklist

- ✅ ECR repository created
- ✅ Docker image pushed to ECR
- ✅ ECS cluster created
- ✅ Task definition registered
- ✅ Security group configured
- ✅ Task running successfully
- ✅ Public IP assigned
- ✅ Application accessible via browser
- ✅ Can create users via UI
- ✅ API endpoints working
- ✅ Logs visible in CloudWatch

---

## 📞 Next Steps

### Testing:
1. ✅ Test all API endpoints
2. ✅ Run JMeter performance test (update IP in JMX file)
3. ✅ Monitor CloudWatch logs

### Learning:
1. 📚 Explore CloudWatch metrics
2. 📚 Try creating an ECS Service (for auto-restart)
3. 📚 Learn about Application Load Balancer
4. 📚 Explore auto-scaling configurations

### Production:
1. 🚀 Add Application Load Balancer for fixed URL
2. 🚀 Set up custom domain with Route 53
3. 🚀 Enable HTTPS with ACM certificate
4. 🚀 Add RDS database for persistence
5. 🚀 Implement CI/CD pipeline

---

**Congratulations! You've deployed your application to AWS ECS using only the Console! 🎊**

For questions, refer back to `MANUAL_AWS_DEPLOYMENT.md` or `README.md`.

