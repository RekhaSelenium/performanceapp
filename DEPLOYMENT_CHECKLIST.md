# Deployment Checklist

## 📋 Pre-Deployment Checklist

### Local Development Setup
- [ ] Node.js 18+ installed
- [ ] npm installed
- [ ] Git configured
- [ ] Project dependencies installed (`npm install`)
- [ ] Application runs locally (`npm start`)
- [ ] Can access UI at http://localhost:3000
- [ ] API endpoints respond correctly
- [ ] Form submission works

### Performance Testing Setup
- [ ] Apache JMeter installed
- [ ] JMeter in system PATH
- [ ] Can open `performance-test.jmx`
- [ ] Baseline test completed (1 user)
- [ ] Load test completed (50 users)
- [ ] Performance metrics documented
- [ ] Error rate < 1%

### AWS Prerequisites
- [ ] AWS Account created
- [ ] AWS CLI installed
- [ ] AWS CLI configured (`aws configure`)
- [ ] IAM user with appropriate permissions
- [ ] Docker installed
- [ ] Docker daemon running
- [ ] Can run `aws sts get-caller-identity`

## 🚀 AWS Deployment Steps

### Phase 1: Infrastructure Setup

#### Step 1.1: Verify AWS Access
```bash
aws sts get-caller-identity
```
Expected: Your account ID, user ARN, and user ID

#### Step 1.2: Choose Region
- [ ] Region selected (e.g., us-east-1)
- [ ] Region updated in scripts if needed
- [ ] Verify region supports ECS Fargate

#### Step 1.3: Run Infrastructure Setup
```bash
cd aws-ecs
chmod +x setup-infrastructure.sh
./setup-infrastructure.sh
```

**Created Resources:**
- [ ] VPC with CIDR 10.0.0.0/16
- [ ] Two subnets in different AZs
- [ ] Internet Gateway
- [ ] Route Table
- [ ] Security Group (ports 80, 3000)
- [ ] Application Load Balancer
- [ ] Target Group
- [ ] IAM Roles (ecsTaskExecutionRole, ecsTaskRole)

#### Step 1.4: Save Configuration
- [ ] `infrastructure-config.txt` created
- [ ] VPC ID noted
- [ ] Subnet IDs noted
- [ ] Security Group ID noted
- [ ] ALB ARN noted
- [ ] Target Group ARN noted
- [ ] ALB DNS name noted

### Phase 2: Configuration Updates

#### Step 2.1: Update Task Definition
Edit `aws-ecs/task-definition.json`:
- [ ] Replace `YOUR_ACCOUNT_ID` with actual account ID
- [ ] Replace `YOUR_REGION` with actual region (both places)
- [ ] Verify ECR image URL format
- [ ] Verify log group name

#### Step 2.2: Update Service Definition
Edit `aws-ecs/service-definition.json`:
- [ ] Replace subnet IDs (2 values)
- [ ] Replace security group ID
- [ ] Replace target group ARN
- [ ] Verify desired count (2)
- [ ] Verify container name matches task definition

#### Step 2.3: Update Deployment Script
Edit `aws-ecs/deploy.sh` (if needed):
- [ ] AWS_REGION matches your region
- [ ] ECR_REPOSITORY_NAME is correct
- [ ] ECS_CLUSTER_NAME is correct
- [ ] ECS_SERVICE_NAME is correct

### Phase 3: Initial Deployment

#### Step 3.1: Make Deploy Script Executable
```bash
chmod +x deploy.sh
```

#### Step 3.2: Run Deployment
```bash
./deploy.sh
```

**Expected Actions:**
- [ ] ECR repository created/verified
- [ ] Docker login successful
- [ ] Docker image built successfully
- [ ] Docker image tagged
- [ ] Image pushed to ECR
- [ ] CloudWatch log group created
- [ ] Task definition registered
- [ ] Task revision number received

#### Step 3.3: Create ECS Cluster (if needed)
```bash
aws ecs create-cluster \
  --cluster-name user-registration-cluster \
  --region YOUR_REGION
```
- [ ] Cluster status: ACTIVE

#### Step 3.4: Create ECS Service
```bash
aws ecs create-service \
  --cluster user-registration-cluster \
  --service-name user-registration-service \
  --cli-input-json file://service-definition.json \
  --region YOUR_REGION
```
- [ ] Service created successfully
- [ ] Service status: ACTIVE
- [ ] Tasks starting

### Phase 4: Verification

#### Step 4.1: Check Service Status
```bash
aws ecs describe-services \
  --cluster user-registration-cluster \
  --services user-registration-service \
  --region YOUR_REGION
```
- [ ] Running count matches desired count
- [ ] Deployment status: PRIMARY
- [ ] Health check passing

#### Step 4.2: Check Running Tasks
```bash
aws ecs list-tasks \
  --cluster user-registration-cluster \
  --service-name user-registration-service \
  --region YOUR_REGION
```
- [ ] Expected number of tasks running
- [ ] Task status: RUNNING

#### Step 4.3: Check Task Health
```bash
aws ecs describe-tasks \
  --cluster user-registration-cluster \
  --tasks TASK_ARN \
  --region YOUR_REGION
```
- [ ] Health status: HEALTHY
- [ ] Last status: RUNNING
- [ ] No error messages

#### Step 4.4: Check Target Health
```bash
aws elbv2 describe-target-health \
  --target-group-arn YOUR_TARGET_GROUP_ARN \
  --region YOUR_REGION
```
- [ ] Target state: healthy
- [ ] All targets registered

#### Step 4.5: Test ALB Endpoint
```bash
# Get ALB DNS
ALB_DNS=$(aws elbv2 describe-load-balancers \
  --region YOUR_REGION \
  --query 'LoadBalancers[?LoadBalancerName==`user-registration-app-alb`].DNSName' \
  --output text)

# Test health endpoint
curl http://$ALB_DNS/health

# Test API
curl http://$ALB_DNS/api/users
```
- [ ] Health endpoint returns 200
- [ ] API endpoints accessible
- [ ] UI loads in browser

#### Step 4.6: Test UI Access
- [ ] Open `http://ALB_DNS` in browser
- [ ] UI loads without errors
- [ ] Can submit registration form
- [ ] Users list updates
- [ ] No console errors

### Phase 5: Performance Testing

#### Step 5.1: Update JMeter Configuration
Edit `performance-test.jmx`:
- [ ] BASE_URL set to ALB DNS (without http://)
- [ ] PORT set to 80
- [ ] PROTOCOL set to http

#### Step 5.2: Run Performance Test
```bash
jmeter -n -t performance-test.jmx -l aws-results.jtl -e -o aws-report/
```
- [ ] Test completes without errors
- [ ] Report generated
- [ ] Review results in `aws-report/index.html`

#### Step 5.3: Verify Performance Metrics
- [ ] Average response time < 200ms
- [ ] Error rate < 1%
- [ ] Throughput > 100 req/sec
- [ ] 95th percentile < 400ms

### Phase 6: Monitoring Setup

#### Step 6.1: CloudWatch Logs
```bash
aws logs tail /ecs/user-registration-app --follow --region YOUR_REGION
```
- [ ] Logs visible
- [ ] No error messages
- [ ] Application started successfully

#### Step 6.2: CloudWatch Metrics
- [ ] Navigate to CloudWatch Console
- [ ] Find ECS metrics
- [ ] Check CPU utilization
- [ ] Check memory utilization
- [ ] Set up alarms if needed

#### Step 6.3: Create Alarms (Optional)
```bash
# High CPU alarm
aws cloudwatch put-metric-alarm \
  --alarm-name user-registration-high-cpu \
  --alarm-description "Alert when CPU exceeds 80%" \
  --metric-name CPUUtilization \
  --namespace AWS/ECS \
  --statistic Average \
  --period 300 \
  --threshold 80 \
  --comparison-operator GreaterThanThreshold \
  --evaluation-periods 2
```
- [ ] CPU alarm created
- [ ] Memory alarm created (if needed)
- [ ] Error rate alarm created (if needed)

## 🔄 Update/Redeployment

### For Code Changes
1. [ ] Make code changes
2. [ ] Test locally
3. [ ] Run `./deploy.sh`
4. [ ] Verify deployment
5. [ ] Monitor for errors

### For Configuration Changes
1. [ ] Update task definition
2. [ ] Register new task definition
3. [ ] Update service
4. [ ] Force new deployment

## 🧹 Cleanup (If Needed)

### Delete Service
```bash
aws ecs update-service \
  --cluster user-registration-cluster \
  --service user-registration-service \
  --desired-count 0 \
  --region YOUR_REGION

aws ecs delete-service \
  --cluster user-registration-cluster \
  --service user-registration-service \
  --region YOUR_REGION
```

### Delete Cluster
```bash
aws ecs delete-cluster \
  --cluster user-registration-cluster \
  --region YOUR_REGION
```

### Delete Load Balancer
```bash
aws elbv2 delete-load-balancer \
  --load-balancer-arn YOUR_ALB_ARN \
  --region YOUR_REGION
```

### Delete Target Group
```bash
aws elbv2 delete-target-group \
  --target-group-arn YOUR_TG_ARN \
  --region YOUR_REGION
```

### Delete VPC Resources
```bash
# Delete subnets, route tables, internet gateway, security groups
# Delete VPC
```

### Delete ECR Repository
```bash
aws ecr delete-repository \
  --repository-name user-registration-app \
  --force \
  --region YOUR_REGION
```

## ✅ Success Criteria

Your deployment is successful when ALL of these are true:
- [ ] Application accessible via ALB DNS
- [ ] UI loads and functions correctly
- [ ] API endpoints respond as expected
- [ ] Users can be created and listed
- [ ] Health check returns 200
- [ ] No errors in CloudWatch logs
- [ ] ECS tasks are healthy
- [ ] Target group shows healthy targets
- [ ] Performance tests pass
- [ ] Error rate < 1%
- [ ] Response times acceptable

## 📞 Troubleshooting Guide

### Tasks Not Starting
**Check:**
- [ ] Task definition valid
- [ ] ECR image exists and accessible
- [ ] IAM roles have correct permissions
- [ ] Subnets have internet access
- [ ] Security groups allow traffic

### Health Checks Failing
**Check:**
- [ ] Container is running
- [ ] Health endpoint accessible
- [ ] Security group allows ALB traffic
- [ ] Application listening on correct port

### High Error Rate
**Check:**
- [ ] CloudWatch logs for errors
- [ ] Application configuration
- [ ] Resource limits (CPU/memory)
- [ ] External dependencies

### Slow Response Times
**Check:**
- [ ] CPU/memory utilization
- [ ] Network latency
- [ ] Scale up resources
- [ ] Increase task count

## 📊 Post-Deployment

- [ ] Document ALB DNS name
- [ ] Share access URL with team
- [ ] Schedule performance tests
- [ ] Set up monitoring alerts
- [ ] Document any issues encountered
- [ ] Create runbook for operations
- [ ] Plan for scaling strategy
- [ ] Consider domain name/SSL
- [ ] Implement backup strategy (if using DB)
- [ ] Review costs and optimize

## 🎉 Deployment Complete!

Congratulations! Your application is now running on AWS ECS.

**Access URL:** http://YOUR_ALB_DNS_NAME

**Next Steps:**
1. Run regular performance tests
2. Monitor CloudWatch metrics
3. Optimize based on usage
4. Plan for production features
5. Implement CI/CD pipeline

---

**Questions or Issues?**
- Check CloudWatch Logs
- Review AWS ECS Console
- Verify security group rules
- Test endpoints with curl
- Review this checklist again

