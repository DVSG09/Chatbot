#!/bin/bash

# DigitalOcean App Platform Deployment Script for Sarathi Chatbot
# This script deploys to DigitalOcean App Platform (Python/Django server)

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}🚀 DigitalOcean App Platform Deployment for Sarathi Chatbot${NC}"
echo "=============================================================="

# Check if doctl is installed
if ! command -v doctl &> /dev/null; then
    echo -e "${RED}❌ doctl CLI is not installed. Please install it first:${NC}"
    echo "https://docs.digitalocean.com/reference/doctl/how-to/install/"
    exit 1
fi

# Check if user is authenticated
if ! doctl account get &> /dev/null; then
    echo -e "${RED}❌ Please authenticate with DigitalOcean first:${NC}"
    echo "doctl auth init"
    exit 1
fi

echo -e "${YELLOW}📋 Prerequisites check passed!${NC}"

# Check if git repository is set up
if [ ! -d ".git" ]; then
    echo -e "${YELLOW}📦 Initializing git repository...${NC}"
    git init
    git add .
    git commit -m "Initial commit for DigitalOcean App Platform deployment"
fi

# Check if remote repository is configured
if ! git remote get-url origin &> /dev/null; then
    echo -e "${RED}❌ No remote repository configured. Please set up a GitHub repository:${NC}"
    echo "1. Create a new repository on GitHub"
    echo "2. Run: git remote add origin https://github.com/your-username/sarathi-backend.git"
    echo "3. Run: git push -u origin main"
    exit 1
fi

echo -e "${YELLOW}📦 Checking git status...${NC}"
git status

# Ask user to confirm deployment
echo -e "${YELLOW}⚠️  Before deploying, please ensure:${NC}"
echo "1. Your code is committed and pushed to GitHub"
echo "2. You have updated the repository URL in app.yaml"
echo "3. You have sufficient DigitalOcean credits"
echo ""
read -p "Are you ready to deploy? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo -e "${YELLOW}Deployment cancelled.${NC}"
    exit 1
fi

# Deploy to DigitalOcean App Platform
echo -e "${YELLOW}🚀 Deploying to DigitalOcean App Platform...${NC}"

# Create the app
doctl apps create --spec app.yaml --wait

echo -e "${GREEN}✅ Deployment completed successfully!${NC}"
echo "=============================================================="

# Get app information
APP_ID=$(doctl apps list --format ID,Spec.Name --no-header | grep sarathi-chatbot | awk '{print $1}')

if [ ! -z "$APP_ID" ]; then
    echo -e "${GREEN}🌐 Your Sarathi Chatbot is now available at:${NC}"
    doctl apps get $APP_ID --format Spec.Services[0].Routes[0].URL --no-header
    
    echo -e "${GREEN}📖 API Documentation:${NC}"
    doctl apps get $APP_ID --format Spec.Services[0].Routes[0].URL --no-header | sed 's|$|/docs|'
    
    echo -e "${GREEN}💚 Health Check:${NC}"
    doctl apps get $APP_ID --format Spec.Services[0].Routes[0].URL --no-header | sed 's|$|/health|'
    
    echo ""
    echo -e "${YELLOW}📝 Useful commands:${NC}"
    echo "  View app logs:    doctl apps logs $APP_ID"
    echo "  View app status:  doctl apps get $APP_ID"
    echo "  Update app:       doctl apps update $APP_ID --spec app.yaml"
    echo "  Delete app:       doctl apps delete $APP_ID"
else
    echo -e "${YELLOW}⚠️  Could not retrieve app information. Please check the DigitalOcean dashboard.${NC}"
fi

echo ""
echo -e "${YELLOW}📋 Next steps:${NC}"
echo "1. Set up a custom domain in the DigitalOcean dashboard"
echo "2. Configure SSL certificates (automatic with custom domain)"
echo "3. Set up monitoring and alerts"
echo "4. Configure environment variables as needed"
echo "5. Set up database backups"
