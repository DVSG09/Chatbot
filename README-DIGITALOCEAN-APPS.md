# DigitalOcean App Platform Deployment Guide

This guide will help you deploy the Sarathi Chatbot to DigitalOcean App Platform using the Python/Django server option.

## 🎯 Why DigitalOcean App Platform?

- **Managed Platform**: No server management required
- **Automatic Scaling**: Handles traffic spikes automatically
- **Built-in SSL**: Automatic HTTPS certificates
- **Database Integration**: Managed PostgreSQL database
- **Git Integration**: Automatic deployments from GitHub
- **Cost Effective**: Pay only for what you use

## 📋 Prerequisites

1. **DigitalOcean Account**: Sign up at [digitalocean.com](https://digitalocean.com)
2. **GitHub Repository**: Your code must be in a GitHub repository
3. **doctl CLI**: DigitalOcean command-line tool
4. **Domain Name**: Optional, but recommended for production

## 🚀 Quick Deployment

### Step 1: Prepare Your Repository

1. **Create a GitHub repository:**
   ```bash
   # Initialize git if not already done
   git init
   git add .
   git commit -m "Initial commit"
   
   # Create repository on GitHub and push
   git remote add origin https://github.com/your-username/sarathi-backend.git
   git push -u origin main
   ```

2. **Update the app.yaml file:**
   ```yaml
   # Change this line in app.yaml
   github:
     repo: your-username/sarathi-backend  # Replace with your actual repo
     branch: main
   ```

### Step 2: Install and Configure doctl

```bash
# Install doctl
# macOS
brew install doctl

# Linux
snap install doctl

# Authenticate
doctl auth init
```

### Step 3: Deploy

```bash
# Make the deployment script executable
chmod +x deploy-digitalocean-apps.sh

# Run the deployment
./deploy-digitalocean-apps.sh
```

## 🛠️ Manual Deployment via Dashboard

### Step 1: Access App Platform

1. Go to [DigitalOcean App Platform](https://cloud.digitalocean.com/apps)
2. Click "Create App"

### Step 2: Connect Your Repository

1. Choose "GitHub" as your source
2. Select your `sarathi-backend` repository
3. Choose the `main` branch

### Step 3: Configure the App

1. **Environment**: Select "Python"
2. **Build Command**: Leave empty (auto-detected)
3. **Run Command**: `uvicorn app.main:app --host 0.0.0.0 --port $PORT --workers 1`
4. **HTTP Port**: `8000`

### Step 4: Configure Environment Variables

Add these environment variables:

| Key | Value |
|-----|-------|
| `APP_NAME` | `Sarathi` |
| `APP_ENV` | `production` |
| `LOG_LEVEL` | `info` |
| `KMP_DUPLICATE_LIB_OK` | `TRUE` |
| `PORT` | `8000` |

### Step 5: Add Database (Optional)

1. Click "Add Resource" → "Database"
2. Choose "PostgreSQL"
3. Select size: `db-s-1vcpu-1gb` ($15/month)
4. Add environment variable: `DATABASE_URL` = `${database.DATABASE_URL}`

### Step 6: Configure Resources

- **Instance Size**: `Basic S` ($12/month)
- **Instance Count**: `1` (auto-scales as needed)

### Step 7: Deploy

1. Click "Create Resources"
2. Wait for deployment to complete (5-10 minutes)

## 🔧 Configuration Files

### app.yaml
```yaml
name: sarathi-chatbot
services:
- name: sarathi-backend
  source_dir: /
  github:
    repo: your-username/sarathi-backend
    branch: main
  run_command: uvicorn app.main:app --host 0.0.0.0 --port $PORT --workers 1
  environment_slug: python
  instance_count: 1
  instance_size_slug: basic-s
  http_port: 8000
  routes:
  - path: /
  envs:
  - key: APP_NAME
    value: Sarathi
  - key: APP_ENV
    value: production
  - key: LOG_LEVEL
    value: info
  - key: KMP_DUPLICATE_LIB_OK
    value: TRUE
  - key: PORT
    value: "8000"
  - key: DATABASE_URL
    value: ${sarathi-db.DATABASE_URL}
  databases:
  - name: sarathi-db
    engine: PG
    version: "12"
    size: db-s-1vcpu-1gb
```

### requirements-digitalocean.txt
```
# Core FastAPI dependencies
fastapi==0.116.1
uvicorn[standard]==0.35.0
pydantic==2.11.7
pydantic-settings==2.10.1

# Database dependencies
sqlalchemy==2.0.23
psycopg2-binary==2.9.9
alembic==1.13.1

# AI and ML dependencies
sentence-transformers==2.5.1
numpy==1.26.4
torch==2.8.0
transformers==4.38.2
scikit-learn==1.3.2

# Utilities
python-dotenv==1.1.1
python-multipart==0.0.20
orjson==3.11.1
ujson==5.10.0
```

## 🌐 Domain Configuration

### Custom Domain Setup

1. **In DigitalOcean Dashboard:**
   - Go to your app
   - Click "Settings" → "Domains"
   - Add your custom domain

2. **At Your Domain Registrar:**
   - Add CNAME record pointing to your app's URL
   - Example: `@` → `your-app-name.ondigitalocean.app`

### SSL Certificate

- **Automatic**: SSL certificates are automatically provisioned
- **Custom Domain**: SSL is automatically configured when you add a custom domain

## 📊 Monitoring and Logs

### View Logs

```bash
# Via CLI
doctl apps logs your-app-id

# Via Dashboard
# Go to your app → "Runtime Logs"
```

### Monitor Performance

- **Dashboard**: Real-time metrics in the DigitalOcean dashboard
- **Alerts**: Set up alerts for high CPU/memory usage
- **Uptime**: Built-in uptime monitoring

## 🔄 Updates and Maintenance

### Update Your App

```bash
# Push changes to GitHub
git add .
git commit -m "Update app"
git push origin main

# DigitalOcean will automatically redeploy
```

### Manual Update via CLI

```bash
# Update app configuration
doctl apps update your-app-id --spec app.yaml

# Force redeploy
doctl apps create-deployment your-app-id
```

## 💰 Cost Breakdown

### Monthly Costs:

- **App Instance**: $12/month (Basic S)
- **Database**: $15/month (PostgreSQL, optional)
- **Total**: $12-27/month

### Cost Optimization:

- **Development**: Use `basic-xxs` ($5/month)
- **Production**: Use `basic-s` ($12/month)
- **High Traffic**: Use `basic-m` ($24/month)

## 🚨 Troubleshooting

### Common Issues

1. **Build Failures:**
   ```bash
   # Check build logs
   doctl apps logs your-app-id --type build
   ```

2. **Runtime Errors:**
   ```bash
   # Check runtime logs
   doctl apps logs your-app-id --type run
   ```

3. **Environment Variables:**
   - Verify all required env vars are set
   - Check for typos in variable names

4. **Database Connection:**
   - Ensure `DATABASE_URL` is correctly set
   - Check database is running and accessible

### Performance Issues

1. **High Memory Usage:**
   - Upgrade to larger instance size
   - Optimize your application code

2. **Slow Response Times:**
   - Check database query performance
   - Consider adding caching

3. **Cold Starts:**
   - Keep at least 1 instance running
   - Use connection pooling

## 🔒 Security Best Practices

1. **Environment Variables:**
   - Never commit secrets to git
   - Use DigitalOcean's secret management

2. **Database Security:**
   - Use managed PostgreSQL
   - Enable SSL connections

3. **Network Security:**
   - App Platform handles firewall rules
   - Use HTTPS for all connections

## 📈 Scaling

### Automatic Scaling

- **CPU-based**: Scales based on CPU usage
- **Memory-based**: Scales based on memory usage
- **Custom**: Set minimum and maximum instances

### Manual Scaling

```bash
# Scale to 3 instances
doctl apps update your-app-id --instance-count 3
```

## 🎉 Success!

After deployment, your app will be available at:

- **App URL**: `https://your-app-name.ondigitalocean.app`
- **API Docs**: `https://your-app-name.ondigitalocean.app/docs`
- **Health Check**: `https://your-app-name.ondigitalocean.app/health`

## 📞 Support

- **DigitalOcean Support**: Available in the dashboard
- **Documentation**: [DigitalOcean App Platform Docs](https://docs.digitalocean.com/products/app-platform/)
- **Community**: [DigitalOcean Community](https://www.digitalocean.com/community)
