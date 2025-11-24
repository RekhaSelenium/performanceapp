# 🚀 Quick Start Guide

## Get Running in 5 Minutes!

### Option 1: Windows Quick Start (Easiest)

```cmd
# Double-click start-local.bat
# OR run in terminal:
start-local.bat
```

That's it! Open browser to http://localhost:3000

### Option 2: Manual Start (All Platforms)

```bash
# Install dependencies
npm install

# Start the server
npm start
```

Open browser to http://localhost:3000

## What You'll See

1. **User Registration Form**
   - Username field
   - First Name field
   - Last Name field
   - Submit button

2. **Registered Users List**
   - Shows all registered users
   - Auto-refreshes every 10 seconds
   - Displays user details with timestamps

## Try It Out

1. Fill in the form:
   - Username: `johndoe`
   - First Name: `John`
   - Last Name: `Doe`

2. Click **Submit**

3. Watch the user appear in the list on the right!

## Test the API

```bash
# Health check
curl http://localhost:3000/health

# Create a user
curl -X POST http://localhost:3000/api/users \
  -H "Content-Type: application/json" \
  -d "{\"username\":\"testuser\",\"firstname\":\"Test\",\"lastname\":\"User\"}"

# Get all users
curl http://localhost:3000/api/users
```

## Next Steps

### 📊 Run Performance Tests

1. **Install JMeter** (if not already installed)
   - Download from: https://jmeter.apache.org/download_jmeter.cgi
   - Extract and add to PATH

2. **Run the test:**
   ```bash
   # GUI Mode (recommended for first time)
   jmeter -t performance-test.jmx
   
   # CLI Mode (for actual testing)
   jmeter -n -t performance-test.jmx -l results.jtl -e -o report/
   ```

3. **View results:**
   - Open `report/index.html` in browser

### ☁️ Deploy to AWS

Follow the comprehensive guide:

```bash
# Read the deployment checklist
cat DEPLOYMENT_CHECKLIST.md

# Then follow these steps:
cd aws-ecs
./setup-infrastructure.sh    # First time only
./deploy.sh                   # Every deployment
```

## Project Structure

```
Performancehackthon/
├── server.js                 # Backend API
├── package.json              # Dependencies
├── public/                   # Frontend files
│   ├── index.html           # UI
│   ├── styles.css           # Styling
│   └── app.js               # Frontend logic
├── performance-test.jmx     # JMeter test
├── Dockerfile               # Container config
└── aws-ecs/                 # AWS deployment
    ├── deploy.sh
    └── setup-infrastructure.sh
```

## Common Commands

```bash
# Development (auto-reload)
npm run dev

# Production
npm start

# Docker build
docker build -t user-registration-app .

# Docker run
docker run -p 3000:3000 user-registration-app

# View logs (if running in Docker)
docker logs <container-id>
```

## Documentation

- 📖 **Full README**: `README.md` - Complete documentation
- 🧪 **Performance Guide**: `PERFORMANCE_TESTING_GUIDE.md` - Testing details
- ✅ **Deployment Checklist**: `DEPLOYMENT_CHECKLIST.md` - AWS deployment steps

## API Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/health` | Health check |
| GET | `/api/users` | Get all users |
| POST | `/api/users` | Create user |
| GET | `/api/users/:id` | Get user by ID |
| PUT | `/api/users/:id` | Update user |
| DELETE | `/api/users/:id` | Delete user |

## Features

✅ Modern, responsive UI
✅ Real-time user list updates
✅ Form validation
✅ RESTful API
✅ Error handling
✅ Health monitoring
✅ Performance testing ready
✅ Docker containerized
✅ AWS ECS deployment ready

## Troubleshooting

### Port 3000 already in use?
```bash
# Windows
netstat -ano | findstr :3000
taskkill /PID <PID> /F

# Linux/Mac
lsof -ti:3000 | xargs kill -9
```

### Dependencies not installing?
```bash
# Clear npm cache
npm cache clean --force
rm -rf node_modules package-lock.json
npm install
```

### Application not starting?
- Check Node.js version: `node --version` (need 18+)
- Check npm version: `npm --version`
- Review error messages in terminal
- Check if all files exist

## Need Help?

1. Check `README.md` for detailed documentation
2. Review `DEPLOYMENT_CHECKLIST.md` for AWS issues
3. See `PERFORMANCE_TESTING_GUIDE.md` for JMeter help

## What's Included

✅ **Full-Stack Application**
   - Node.js/Express backend
   - Beautiful HTML/CSS/JS frontend
   - RESTful API with CRUD operations

✅ **Performance Testing**
   - JMeter test plan (performance-test.jmx)
   - 50 concurrent users
   - Multiple test scenarios
   - Comprehensive reporting

✅ **Containerization**
   - Optimized Dockerfile
   - Health checks
   - Production-ready

✅ **AWS Deployment**
   - ECS Fargate configuration
   - Load balancer setup
   - Auto-scaling ready
   - Automated deployment scripts

✅ **Documentation**
   - Comprehensive README
   - API documentation
   - Performance testing guide
   - Deployment checklist
   - This quick start guide

## Performance Expectations

### Local Testing
- Response Time: < 50ms
- Throughput: > 500 req/sec
- Handles 50+ concurrent users

### AWS ECS (Fargate 0.25 vCPU)
- Response Time: < 150ms
- Throughput: > 200 req/sec
- Auto-scales on demand

## Success Indicators

You'll know it's working when:
- ✅ Browser loads the UI at localhost:3000
- ✅ Form submission creates users
- ✅ User list shows registered users
- ✅ Health check returns `{"status":"healthy"}`
- ✅ JMeter tests pass with < 1% errors
- ✅ AWS deployment shows ACTIVE service

## Tips

💡 **Development**: Use `npm run dev` for auto-reload
💡 **Testing**: Start with 1 user in JMeter to baseline
💡 **AWS**: Complete infrastructure setup before deployment
💡 **Costs**: AWS free tier covers most of this for 12 months
💡 **Scaling**: Increase `desiredCount` in service definition

---

## Ready to Start?

### Right Now (Local):
```bash
npm install && npm start
```
Then open: http://localhost:3000

### Performance Test (After local start):
```bash
jmeter -t performance-test.jmx
```

### Deploy to AWS (When ready):
```bash
cd aws-ecs
./setup-infrastructure.sh
./deploy.sh
```

---

**That's it! You're ready to go! 🎉**

Happy coding! If you need detailed information, check the comprehensive README.md file.

