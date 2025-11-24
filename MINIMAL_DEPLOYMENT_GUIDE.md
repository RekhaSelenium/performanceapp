# 🚀 Minimal AWS ECS Deployment Guide

## Overview

This is the **simplest way** to deploy your app to AWS ECS:
- ✅ Uses **default VPC** (no new VPC creation)
- ✅ **No Load Balancer** (direct access via public IP)
- ✅ **Single task** (minimal cost)
- ✅ **3 simple scripts** to deploy and run

**Estimated Cost**: $5-10/month (if running 24/7) or ~$0.30/day

---

## Prerequisites

1. **AWS Account** with credentials configured
2. **AWS CLI** installed
3. **Docker** installed and running
4. **jq** installed (for parsing JSON)
   ```bash
   # Windows (using Chocolatey)
   choco install jq
   
   # Or download from: https://stedolan.github.io/jq/download/
   ```

### Verify Setup
```bash
aws sts get-caller-identity
docker --version
jq --version
```

---

## Quick Start (3 Steps)

### Step 1: Deploy Infrastructure & Image
```bash
cd aws-ecs
chmod +x minimal-deploy.sh
./minimal-deploy.sh
```

**What it does:**
- Creates ECR repository
- Builds and pushes Docker image
- Creates ECS cluster
- Registers task definition
- Creates minimal security group
- Uses default VPC and subnets

**Time**: 3-5 minutes

### Step 2: Run Your Task
```bash
chmod +x run-task.sh
./run-task.sh
```

**What it does:**
- Starts a Fargate task
- Assigns a public IP
- Shows you the access URL

**Time**: 30-60 seconds

### Step 3: Access Your App
```
http://YOUR-PUBLIC-IP:3000
```

The script will display the URL!

---

## Complete Commands

### Initial Deployment
```bash
cd aws-ecs

# Make scripts executable
chmod +x minimal-deploy.sh run-task.sh get-task-ip.sh stop-task.sh

# Deploy
./minimal-deploy.sh

# Run task
./run-task.sh
```

### Get Public IP (if needed)
```bash
./get-task-ip.sh
```

### Stop Task
```bash
./stop-task.sh
```

### View Logs
```bash
aws logs tail /ecs/user-registration-app --follow --region us-east-1
```

### Update Code & Redeploy
```bash
# After making code changes
./minimal-deploy.sh    # Rebuilds and pushes new image
./stop-task.sh         # Stop old task (if running)
./run-task.sh          # Start new task
```

---

## What Gets Created

### AWS Resources
- ✅ **ECR Repository** - Stores Docker image
- ✅ **ECS Cluster** - Container orchestration
- ✅ **Task Definition** - Container specs
- ✅ **Security Group** - Allows port 3000
- ✅ **CloudWatch Log Group** - Application logs

### What's NOT Created (Keeping it Minimal)
- ❌ No new VPC
- ❌ No Load Balancer
- ❌ No Auto Scaling
- ❌ No NAT Gateway
- ❌ No Custom subnets

---

## Important Notes

### IAM Role Requirement
The scripts assume `ecsTaskExecutionRole` exists. If not, create it:

```bash
# Create trust policy file
cat > trust-policy.json <<EOF
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": {"Service": "ecs-tasks.amazonaws.com"},
    "Action": "sts:AssumeRole"
  }]
}
EOF

# Create role
aws iam create-role \
  --role-name ecsTaskExecutionRole \
  --assume-role-policy-document file://trust-policy.json

# Attach policy
aws iam attach-role-policy \
  --role-name ecsTaskExecutionRole \
  --policy-arn arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy

# Clean up
rm trust-policy.json
```

### Public IP Changes
- Each time you run a task, you get a **new public IP**
- IP is only valid while task is running
- For permanent URL, consider adding a Load Balancer later

### Stopping Tasks
- Running tasks cost money (~$0.01/hour)
- Always stop tasks when not in use: `./stop-task.sh`
- Or manually: `aws ecs list-tasks --cluster user-registration-cluster`

---

## Cost Breakdown

### Pay-Per-Use Pricing
- **Fargate Task**: $0.012/hour (0.25 vCPU + 512MB)
- **Data Transfer**: $0.09/GB (first 100GB/month free)
- **ECR Storage**: $0.10/GB-month
- **CloudWatch Logs**: $0.50/GB

### Example Costs
| Usage | Monthly Cost |
|-------|--------------|
| 1 hour/day | ~$0.36/month |
| 8 hours/day | ~$2.88/month |
| 24/7 | ~$8.64/month |

**Free Tier**: First 12 months include some free usage!

---

## Troubleshooting

### Task Won't Start
```bash
# Check task status
aws ecs describe-tasks \
  --cluster user-registration-cluster \
  --tasks TASK-ID \
  --region us-east-1

# Check logs
aws logs tail /ecs/user-registration-app --region us-east-1
```

### Can't Access via Public IP
1. Check security group allows port 3000
2. Verify task is RUNNING status
3. Wait 1-2 minutes for full startup
4. Check if public IP is assigned: `./get-task-ip.sh`

### Docker Build Fails
```bash
# Make sure you're in the right directory
cd /path/to/Performancehackthon
cd aws-ecs
./minimal-deploy.sh
```

### Permission Denied
```bash
chmod +x minimal-deploy.sh run-task.sh get-task-ip.sh stop-task.sh
```

---

## Testing Your Deployment

### Test Health Endpoint
```bash
curl http://YOUR-PUBLIC-IP:3000/health
```

### Test API
```bash
# Create user
curl -X POST http://YOUR-PUBLIC-IP:3000/api/users \
  -H "Content-Type: application/json" \
  -d '{"username":"test","firstname":"Test","lastname":"User"}'

# Get users
curl http://YOUR-PUBLIC-IP:3000/api/users
```

### Load Test with JMeter
Update `performance-test.jmx`:
- BASE_URL: `YOUR-PUBLIC-IP`
- PORT: `3000`

Then run:
```bash
jmeter -t performance-test.jmx
```

---

## Cleanup (Delete Everything)

### Stop Running Task
```bash
./stop-task.sh
```

### Delete ECS Resources
```bash
# Delete cluster
aws ecs delete-cluster \
  --cluster user-registration-cluster \
  --region us-east-1
```

### Delete ECR Repository
```bash
aws ecr delete-repository \
  --repository-name user-registration-app \
  --force \
  --region us-east-1
```

### Delete Security Group
```bash
# Get security group ID
SG_ID=$(cat minimal-config.txt | grep SECURITY_GROUP | cut -d'=' -f2)

# Delete it
aws ec2 delete-security-group \
  --group-id $SG_ID \
  --region us-east-1
```

### Delete CloudWatch Logs
```bash
aws logs delete-log-group \
  --log-group-name /ecs/user-registration-app \
  --region us-east-1
```

---

## Upgrade Path

When you need more features, you can add:

### Add Load Balancer
- Permanent URL
- HTTPS/SSL support
- Better for production

### Add Auto Scaling
- Scale based on CPU/memory
- Handle traffic spikes
- Better reliability

### Add Database
- Persistent storage
- RDS or DynamoDB
- User data survives restarts

### Add CI/CD
- GitHub Actions
- Automatic deployments
- Better workflow

---

## Comparison: Minimal vs Full Deployment

| Feature | Minimal | Full |
|---------|---------|------|
| Setup Time | 5 minutes | 30 minutes |
| Cost/Month | $5-10 | $40-50 |
| Load Balancer | ❌ | ✅ |
| Fixed URL | ❌ | ✅ |
| Auto Scaling | ❌ | ✅ |
| High Availability | ❌ | ✅ |
| Production Ready | Testing | Yes |

---

## FAQ

**Q: Can I use this in production?**
A: For testing/demo only. Production needs load balancer and auto-scaling.

**Q: Why does my IP keep changing?**
A: Each task gets a new IP. Use Load Balancer for fixed URL.

**Q: How do I update my code?**
A: Run `./minimal-deploy.sh` again, then restart task.

**Q: Can I run multiple tasks?**
A: Yes, just run `./run-task.sh` multiple times.

**Q: How do I make it run forever?**
A: Tasks can run indefinitely, but you'll pay hourly. Consider ECS Service for auto-restart.

**Q: What if I need HTTPS?**
A: You'll need to add Application Load Balancer with ACM certificate.

---

## Next Steps

1. ✅ Deploy using minimal scripts
2. ✅ Test your application
3. ✅ Run performance tests
4. 📈 Monitor costs in AWS Console
5. 🔄 Upgrade to full deployment when ready

---

## Support

**Scripts Not Working?**
- Check AWS credentials: `aws sts get-caller-identity`
- Verify Docker is running: `docker ps`
- Check region: `us-east-1`

**Need Full Deployment?**
- See `DEPLOYMENT_CHECKLIST.md`
- Run `setup-infrastructure.sh` and `deploy.sh`

---

**That's it! Simple, minimal, and cost-effective! 🎉**

