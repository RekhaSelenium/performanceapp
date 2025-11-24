# Performance Testing Guide

## Quick Start

### 1. Start the Application
```bash
npm start
```

### 2. Run Performance Test

**GUI Mode (for test editing):**
```bash
jmeter -t performance-test.jmx
```

**CLI Mode (for actual testing):**
```bash
jmeter -n -t performance-test.jmx -l results.jtl -e -o report/
```

### 3. View Results
Open `report/index.html` in your browser

## Test Configuration

### Current Setup
- **Virtual Users**: 50 concurrent users
- **Ramp-up Time**: 10 seconds (5 users/second)
- **Iterations**: 10 loops per user
- **Total Requests**: 2000+ (500 user creations + gets)

### Test Scenarios

1. **Health Check** - Validates server is running
2. **Create User** - POST request with random data
3. **Get All Users** - GET request to list users
4. **Get User by ID** - GET specific user (uses ID from create)

### Variables (Modify in JMeter)
- `BASE_URL`: Default `localhost`
- `PORT`: Default `3000`
- `PROTOCOL`: Default `http`

## Performance Metrics

### Key Metrics to Monitor
- **Response Time**: Time taken for request completion
- **Throughput**: Requests per second
- **Error Rate**: Percentage of failed requests
- **Latency**: Time to first byte

### Expected Results (Local Testing)
```
Average Response Time: < 100ms
95th Percentile: < 200ms
Throughput: > 300 req/sec
Error Rate: < 1%
```

### Expected Results (AWS ECS - 0.25 vCPU)
```
Average Response Time: < 150ms
95th Percentile: < 300ms
Throughput: > 200 req/sec
Error Rate: < 1%
```

## Customizing Tests

### Increase Load
Edit Thread Group properties:
- Number of Threads: 100 (from 50)
- Ramp-up Period: 20 (from 10)
- Loop Count: 20 (from 10)

### Test Against AWS
Update User Defined Variables:
```
BASE_URL: your-alb-dns-name.amazonaws.com
PORT: 80
PROTOCOL: http
```

### Change Test Duration
Instead of loop count, use scheduler:
1. Check "Scheduler" checkbox
2. Set Duration: 300 (5 minutes)
3. Set Startup delay: 0

## Analyzing Results

### Report Sections

**1. Dashboard**
- Overview of test execution
- Success/failure rates
- Response times over time

**2. Statistics**
- Detailed metrics per endpoint
- Min, Max, Average times
- Standard deviation

**3. Error Report**
- Failed requests
- Error messages
- Troubleshooting info

**4. Top 5 Errors**
- Most common failures
- Error frequency

**5. Response Times**
- Over time graphs
- Percentile distribution
- Box plots

**6. Throughput**
- Requests per second
- Bandwidth usage

## Interpreting Results

### Good Performance
✅ Error rate < 1%
✅ Average response time < 100ms
✅ Consistent throughput
✅ No timeout errors

### Poor Performance
❌ Error rate > 5%
❌ Average response time > 500ms
❌ Declining throughput over time
❌ Memory/CPU errors

## Common Issues

### High Error Rate
- Check if application is running
- Verify BASE_URL and PORT
- Review server logs for errors
- Check resource limits (CPU/memory)

### Slow Response Times
- Increase server resources
- Check network latency
- Review application code for bottlenecks
- Add caching if needed

### Connection Timeouts
- Increase timeout settings in JMeter
- Check firewall/security groups
- Verify server can handle concurrent connections

## Advanced Testing

### Stress Testing
Gradually increase load until failure:
```
Test 1: 50 users
Test 2: 100 users
Test 3: 200 users
Test 4: 500 users
```
Find the breaking point.

### Endurance Testing
Run constant load for extended period:
```
Users: 50
Duration: 1 hour
Goal: Identify memory leaks
```

### Spike Testing
Sudden load increase:
```
Normal: 10 users
Spike: 500 users for 1 minute
Return: 10 users
```

## Best Practices

1. **Baseline First**: Run test with 1 user to establish baseline
2. **Gradual Increase**: Increase load incrementally
3. **Multiple Runs**: Run tests 3-5 times for consistency
4. **Monitor Resources**: Watch CPU, memory, network
5. **Document Results**: Save reports with timestamps
6. **Compare Versions**: Test before/after code changes

## Reporting

### Generate HTML Report
```bash
jmeter -g results.jtl -o report/
```

### Export Data
Results are saved in `results.jtl` (CSV format)
Can be opened in Excel for custom analysis

### Key Metrics to Report
- Test Configuration (users, duration)
- Average Response Time
- 90th/95th/99th Percentile
- Throughput (req/sec)
- Error Rate
- Resource Utilization

## Integration with CI/CD

### Jenkins Integration
```bash
# Run test and fail build if error rate > 5%
jmeter -n -t performance-test.jmx -l results.jtl -e -o report/
ERROR_RATE=$(grep -c "false" results.jtl)
if [ $ERROR_RATE -gt 100 ]; then exit 1; fi
```

### Automated Testing
```bash
# Daily performance test script
#!/bin/bash
DATE=$(date +%Y%m%d_%H%M%S)
jmeter -n -t performance-test.jmx -l results_$DATE.jtl -e -o report_$DATE/
```

## Monitoring During Tests

### Server Monitoring
```bash
# Watch CPU and memory
htop

# Monitor connections
netstat -an | grep :3000 | wc -l

# Check logs
tail -f /var/log/application.log
```

### AWS ECS Monitoring
```bash
# Watch CloudWatch metrics
aws cloudwatch get-metric-statistics \
  --namespace AWS/ECS \
  --metric-name CPUUtilization \
  --start-time 2024-11-24T00:00:00Z \
  --end-time 2024-11-24T23:59:59Z \
  --period 300 \
  --statistics Average
```

## Performance Tuning Tips

### Application Level
- Enable response compression
- Add caching headers
- Optimize database queries
- Use connection pooling
- Implement rate limiting

### Infrastructure Level
- Scale horizontally (more instances)
- Scale vertically (bigger instances)
- Use CDN for static files
- Optimize load balancer settings
- Enable auto-scaling

### Database Level (if added)
- Add indexes
- Use connection pooling
- Implement caching (Redis)
- Optimize queries
- Consider read replicas

## Troubleshooting

### JMeter Won't Start
```bash
# Check Java version
java -version

# Set JAVA_HOME
export JAVA_HOME=/path/to/java
```

### Out of Memory
Edit `jmeter.bat` or `jmeter.sh`:
```
HEAP="-Xms1g -Xmx1g"
```

### Results Not Generating
- Check disk space
- Verify write permissions
- Ensure results directory doesn't exist

## Resources

- JMeter Documentation: https://jmeter.apache.org/
- Best Practices: https://jmeter.apache.org/usermanual/best-practices.html
- Plugins: https://jmeter-plugins.org/

---

**Happy Performance Testing! 🚀**

