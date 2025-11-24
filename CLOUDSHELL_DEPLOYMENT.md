# ☁️ AWS CloudShell Deployment Guide

## Deploy Without Installing Anything - 100% Browser-Based!

AWS CloudShell is a **browser-based shell** with AWS CLI pre-installed. Perfect when you can't install software locally!

---

## 🚀 Method 1: Using AWS CloudShell (Easiest)

### Overview
1. Export your Docker image as a tar file (locally)
2. Upload tar file to CloudShell
3. Load and push image from CloudShell to ECR
4. Use AWS Console for everything else

### Step 1: Export Docker Image Locally

On your local machine (Windows PowerShell):

```powershell
# Navigate to your project directory
cd C:\Performancehackthon

# Export the Docker image to a tar file
docker save user-registration-app:latest -o user-registration-app.tar

# Verify the file was created
dir user-registration-app.tar
```

**File size**: ~180-200 MB

### Step 2: Open AWS CloudShell

1. Login to **AWS Console**: https://console.aws.amazon.com/
2. Look at the top navigation bar (next to your account name)
3. Click the **CloudShell icon** (looks like >_ terminal icon)
4. A terminal window will open at the bottom of your browser
5. Wait 10-20 seconds for it to initialize

**CloudShell Region**: Make sure you're in **us-east-1** (or your chosen region)

### Step 3: Upload Docker Image to CloudShell

In CloudShell window:

1. Click **Actions** → **Upload file**
2. Browse and select `user-registration-app.tar`
3. Click **Upload**
4. Wait for upload to complete (~2-5 minutes depending on speed)

Verify upload:
```bash
ls -lh user-registration-app.tar
```

### Step 4: Install Docker in CloudShell (One-time)

CloudShell doesn't have Docker by default, but we can use Podman (Docker-compatible):

```bash
# Install Podman (Docker alternative, fully compatible)
sudo yum install -y podman

# Verify installation
podman --version
```

### Step 5: Load and Tag Image

```bash
# Load the image from tar file
podman load -i user-registration-app.tar

# Verify image loaded
podman images

# Get your account ID
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
echo "Account ID: $AWS_ACCOUNT_ID"

# Tag the image for ECR
podman tag user-registration-app:latest ${AWS_ACCOUNT_ID}.dkr.ecr.us-east-1.amazonaws.com/user-registration-app:latest
```

### Step 6: Push to ECR

```bash
# Login to ECR (CloudShell has AWS CLI pre-configured!)
aws ecr get-login-password --region us-east-1 | podman login --username AWS --password-stdin ${AWS_ACCOUNT_ID}.dkr.ecr.us-east-1.amazonaws.com

# Push the image
podman push ${AWS_ACCOUNT_ID}.dkr.ecr.us-east-1.amazonaws.com/user-registration-app:latest
```

### Step 7: Verify in ECR

1. Go to **ECR Console**
2. Click your **user-registration-app** repository
3. You should see your image with tag **latest**

### Step 8: Clean Up CloudShell

```bash
# Remove the tar file to save space
rm user-registration-app.tar

# Optional: Remove local image
podman rmi user-registration-app:latest
```

---

## 🎯 Method 2: Using AWS CodeBuild (No Local Upload)

This method builds your Docker image **directly in AWS** from your code!

### Step 1: Prepare Your Code

You'll need to upload your code to AWS. Options:
- **S3 Bucket**
- **GitHub repository** (easiest)
- **CodeCommit**

### Step 2: Create CodeBuild Project

1. Go to **AWS Console** → **CodeBuild**
2. Click **Create build project**

**Project configuration**:
- **Project name**: `user-registration-build`
- **Description**: Build and push Docker image

**Source**:
- **Source provider**: S3 or GitHub
- If S3: Upload your project as a zip file
- If GitHub: Connect your repository

**Environment**:
- **Environment image**: Managed image
- **Operating system**: Amazon Linux 2
- **Runtime**: Standard
- **Image**: aws/codebuild/standard:7.0
- **Image version**: Always use the latest
- **Privileged**: ✅ **Enable** (required for Docker)
- **Service role**: Create new or use existing

**Buildspec**:
- **Build specifications**: Insert build commands

Click **Insert build commands** and paste:

```yaml
version: 0.2

phases:
  pre_build:
    commands:
      - echo Logging in to Amazon ECR...
      - aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin $AWS_ACCOUNT_ID.dkr.ecr.us-east-1.amazonaws.com
      - REPOSITORY_URI=$AWS_ACCOUNT_ID.dkr.ecr.us-east-1.amazonaws.com/user-registration-app
      - IMAGE_TAG=latest
  build:
    commands:
      - echo Build started on `date`
      - echo Building the Docker image...
      - docker build -t user-registration-app:latest .
      - docker tag user-registration-app:latest $REPOSITORY_URI:$IMAGE_TAG
  post_build:
    commands:
      - echo Build completed on `date`
      - echo Pushing the Docker image...
      - docker push $REPOSITORY_URI:$IMAGE_TAG
```

**Environment variables**:
- Add: `AWS_ACCOUNT_ID` = `098238485267`

3. Click **Create build project**

### Step 3: Start Build

1. Click **Start build**
2. Monitor the build logs
3. Wait 3-5 minutes for completion

Your image will be automatically pushed to ECR!

---

## 🎯 Method 3: Upload to S3, Then Use Lambda

If you have the tar file but CloudShell doesn't work:

### Step 1: Upload to S3

1. Go to **S3 Console**
2. Create bucket: `user-registration-docker-temp`
3. Upload `user-registration-app.tar`

### Step 2: Use EC2 Instance (Temporary)

1. Launch small **t2.micro** EC2 instance (free tier)
2. SSH or use Session Manager
3. Download from S3:
   ```bash
   aws s3 cp s3://user-registration-docker-temp/user-registration-app.tar .
   ```
4. Install Docker:
   ```bash
   sudo yum install docker -y
   sudo service docker start
   ```
5. Load and push:
   ```bash
   docker load -i user-registration-app.tar
   aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin 098238485267.dkr.ecr.us-east-1.amazonaws.com
   docker tag user-registration-app:latest 098238485267.dkr.ecr.us-east-1.amazonaws.com/user-registration-app:latest
   docker push 098238485267.dkr.ecr.us-east-1.amazonaws.com/user-registration-app:latest
   ```
6. Terminate EC2 instance

---

## 🎯 Method 4: Use Portable AWS CLI (No Install)

AWS CLI can run without installation on Windows!

### Step 1: Download Portable Version

1. Download AWS CLI v2 Portable: https://awscli.amazonaws.com/awscli-exe-win-x86_64.zip
2. Extract to a folder (e.g., `C:\aws-cli-portable`)
3. No installation needed!

### Step 2: Use It Directly

```powershell
# Navigate to the extracted folder
cd C:\aws-cli-portable

# Configure (creates .aws folder in your user directory)
.\aws configure

# Use it to push image
.\aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin 098238485267.dkr.ecr.us-east-1.amazonaws.com

# Tag and push
docker tag user-registration-app:latest 098238485267.dkr.ecr.us-east-1.amazonaws.com/user-registration-app:latest
docker push 098238485267.dkr.ecr.us-east-1.amazonaws.com/user-registration-app:latest
```

**Note**: Check if `.zip` downloads are blocked too.

---

## 🎯 Method 5: Use Docker Hub as Intermediate

Push to Docker Hub (public), then import to ECR via AWS Console.

### Step 1: Push to Docker Hub

```powershell
# Login to Docker Hub
docker login

# Tag for Docker Hub
docker tag user-registration-app:latest YOUR_DOCKERHUB_USERNAME/user-registration-app:latest

# Push
docker push YOUR_DOCKERHUB_USERNAME/user-registration-app:latest
```

### Step 2: Import to ECR via CloudShell

1. Open **CloudShell**
2. Pull from Docker Hub and push to ECR:

```bash
# Get account ID
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

# Login to ECR
aws ecr get-login-password --region us-east-1 | podman login --username AWS --password-stdin ${AWS_ACCOUNT_ID}.dkr.ecr.us-east-1.amazonaws.com

# Pull from Docker Hub
podman pull docker.io/YOUR_DOCKERHUB_USERNAME/user-registration-app:latest

# Tag for ECR
podman tag YOUR_DOCKERHUB_USERNAME/user-registration-app:latest ${AWS_ACCOUNT_ID}.dkr.ecr.us-east-1.amazonaws.com/user-registration-app:latest

# Push to ECR
podman push ${AWS_ACCOUNT_ID}.dkr.ecr.us-east-1.amazonaws.com/user-registration-app:latest
```

---

## 📊 Method Comparison

| Method | Difficulty | Time | Restrictions |
|--------|-----------|------|--------------|
| **CloudShell** | Easy | 10 min | Upload ~200MB |
| **CodeBuild** | Medium | 15 min | Need code in S3/GitHub |
| **Portable CLI** | Easy | 5 min | If .zip allowed |
| **Docker Hub** | Easy | 10 min | Public image |
| **EC2 Instance** | Medium | 20 min | Costs ~$0.02 |

---

## ✅ Recommended Approach

**Use AWS CloudShell** - It's the easiest and most straightforward!

### Quick Steps:
```
1. Export Docker image locally (2 min)
2. Upload to CloudShell (5 min)
3. Use Podman to push to ECR (3 min)
4. Continue with AWS Console (from AWS_CONSOLE_DEPLOYMENT.md)
```

---

## 🚨 Troubleshooting

### CloudShell Not Available?
- Check your AWS region (not available in all regions)
- Try switching to us-east-1 or us-west-2
- Your organization may have disabled it

### Upload Too Slow?
- Use Method 2 (CodeBuild) to build directly in AWS
- Or Method 5 (Docker Hub intermediate)

### Podman Not Working?
- Try using `docker` instead if available
- All commands are the same, just replace `podman` with `docker`

---

## 📝 Next Steps After Image is in ECR

Once your image is in ECR, follow the **AWS Console guide** starting from **Step 3**:

📖 Open: `AWS_CONSOLE_DEPLOYMENT.md`

Steps:
- ✅ Step 3: Create ECS Cluster
- ✅ Step 4: Create Task Definition  
- ✅ Step 5: Configure Security Group
- ✅ Step 6: Run Task
- ✅ Step 7: Access Application

---

**No software installation required! Everything through your browser! 🎉**

