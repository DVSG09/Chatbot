#!/bin/bash

# DigitalOcean Deployment Script for Sarathi Chatbot
# This script automates the deployment process on a DigitalOcean droplet

set -e

# Configuration
DROPLET_NAME="sarathi-chatbot"
REGION="nyc1"
SIZE="s-2vcpu-2gb"
IMAGE="ubuntu-22-04-x64"
SSH_KEY_ID=""  # Add your SSH key ID here

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}🚀 DigitalOcean Deployment Script for Sarathi Chatbot${NC}"
echo "=================================================="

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

# Create droplet
echo -e "${YELLOW}🌐 Creating DigitalOcean droplet...${NC}"
DROPLET_ID=$(doctl compute droplet create $DROPLET_NAME \
    --size $SIZE \
    --image $IMAGE \
    --region $REGION \
    --ssh-keys $SSH_KEY_ID \
    --wait \
    --format ID,Name,PublicIPv4 \
    --no-header | awk '{print $1}')

echo -e "${GREEN}✅ Droplet created with ID: $DROPLET_ID${NC}"

# Get droplet IP
echo -e "${YELLOW}🔍 Getting droplet IP address...${NC}"
sleep 30  # Wait for droplet to be ready

DROPLET_IP=$(doctl compute droplet get $DROPLET_ID --format PublicIPv4 --no-header)
echo -e "${GREEN}✅ Droplet IP: $DROPLET_IP${NC}"

# Wait for SSH to be available
echo -e "${YELLOW}⏳ Waiting for SSH to be available...${NC}"
until ssh -o StrictHostKeyChecking=no -o ConnectTimeout=5 root@$DROPLET_IP "echo 'SSH is ready'" 2>/dev/null; do
    echo "Waiting for SSH..."
    sleep 10
done

echo -e "${GREEN}✅ SSH connection established${NC}"

# Setup server
echo -e "${YELLOW}🔧 Setting up server environment...${NC}"
ssh -o StrictHostKeyChecking=no root@$DROPLET_IP << 'EOF'
    # Update system
    apt-get update && apt-get upgrade -y
    
    # Install Docker
    curl -fsSL https://get.docker.com -o get-docker.sh
    sh get-docker.sh
    
    # Install Docker Compose
    curl -L "https://github.com/docker/compose/releases/download/v2.20.0/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
    chmod +x /usr/local/bin/docker-compose
    
    # Create application directory
    mkdir -p /opt/sarathi
    cd /opt/sarathi
    
    # Create docker-compose.yml
    cat > docker-compose.yml << 'DOCKER_COMPOSE_EOF'
version: '3.8'

services:
  sarathi:
    build: .
    ports:
      - "80:8000"
    environment:
      - APP_NAME=Sarathi
      - APP_ENV=production
      - LOG_LEVEL=info
      - KMP_DUPLICATE_LIB_OK=TRUE
      - PORT=8000
    volumes:
      - sarathi_data:/app/data
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:8000/health"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 40s
    deploy:
      resources:
        limits:
          memory: 2G
        reservations:
          memory: 1G

volumes:
  sarathi_data:
    driver: local
DOCKER_COMPOSE_EOF

    # Create Dockerfile
    cat > Dockerfile << 'DOCKERFILE_EOF'
FROM python:3.11-slim

WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y \
    gcc \
    g++ \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements first for better caching
COPY requirements.txt .

# Install Python dependencies
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY . .

# Create data directory
RUN mkdir -p /app/data

# Create non-root user
RUN useradd -m -u 1000 appuser && chown -R appuser:appuser /app
USER appuser

# Expose port
EXPOSE 8000

# Health check
HEALTHCHECK --interval=30s --timeout=30s --start-period=5s --retries=3 \
    CMD curl -f http://localhost:8000/health || exit 1

# Start the application
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
DOCKERFILE_EOF

    # Create .dockerignore
    cat > .dockerignore << 'DOCKERIGNORE_EOF'
# Git
.git
.gitignore

# Python
__pycache__
*.pyc
*.pyo
*.pyd
.Python
env
pip-log.txt
pip-delete-this-directory.txt
.tox
.coverage
.coverage.*
.cache
nosetests.xml
coverage.xml
*.cover
*.log
.git
.mypy_cache
.pytest_cache
.hypothesis

# Virtual environments
.env
.venv
env/
venv/
ENV/
env.bak/
venv.bak/

# IDE
.vscode/
.idea/
*.swp
*.swo

# OS
.DS_Store
.DS_Store?
._*
.Spotlight-V100
.Trashes
ehthumbs.db
Thumbs.db

# Project specific
*.db
*.sqlite
*.sqlite3
tests/
*.test.py
comprehensive_test*.py
demo_feed.py
write_files.py
DOCKERIGNORE_EOF
EOF

echo -e "${GREEN}✅ Server environment setup completed${NC}"

# Copy application files
echo -e "${YELLOW}📁 Copying application files to server...${NC}"
scp -o StrictHostKeyChecking=no -r ../sarathi/* root@$DROPLET_IP:/opt/sarathi/

echo -e "${GREEN}✅ Application files copied${NC}"

# Deploy application
echo -e "${YELLOW}🚀 Deploying application...${NC}"
ssh -o StrictHostKeyChecking=no root@$DROPLET_IP << 'EOF'
    cd /opt/sarathi
    
    # Build and start the application
    docker-compose up --build -d
    
    # Wait for application to be ready
    echo "Waiting for application to start..."
    sleep 60
    
    # Check if application is running
    if curl -f http://localhost/health; then
        echo "✅ Application is running successfully!"
    else
        echo "❌ Application failed to start"
        docker-compose logs
        exit 1
    fi
EOF

echo -e "${GREEN}🎉 Deployment completed successfully!${NC}"
echo "=================================================="
echo -e "${GREEN}🌐 Your Sarathi Chatbot is now available at:${NC}"
echo -e "${GREEN}   http://$DROPLET_IP${NC}"
echo -e "${GREEN}📖 API Documentation:${NC}"
echo -e "${GREEN}   http://$DROPLET_IP/docs${NC}"
echo -e "${GREEN}💚 Health Check:${NC}"
echo -e "${GREEN}   http://$DROPLET_IP/health${NC}"
echo ""
echo -e "${YELLOW}📝 Useful commands:${NC}"
echo "  View logs: ssh root@$DROPLET_IP 'cd /opt/sarathi && docker-compose logs -f'"
echo "  Stop app:  ssh root@$DROPLET_IP 'cd /opt/sarathi && docker-compose down'"
echo "  Restart:   ssh root@$DROPLET_IP 'cd /opt/sarathi && docker-compose restart'"
echo ""
echo -e "${YELLOW}⚠️  Don't forget to:${NC}"
echo "  1. Set up a domain name and point it to $DROPLET_IP"
echo "  2. Configure SSL/TLS certificates (Let's Encrypt)"
echo "  3. Set up monitoring and backups"
echo "  4. Configure firewall rules"
