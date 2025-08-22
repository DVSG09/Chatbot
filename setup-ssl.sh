#!/bin/bash

# SSL Setup Script for Sarathi Chatbot on DigitalOcean
# This script sets up SSL certificates using Let's Encrypt

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}🔒 SSL Setup Script for Sarathi Chatbot${NC}"
echo "=============================================="

# Check if domain is provided
if [ -z "$1" ]; then
    echo -e "${RED}❌ Please provide your domain name:${NC}"
    echo "Usage: $0 your-domain.com"
    exit 1
fi

DOMAIN=$1
EMAIL="admin@$DOMAIN"  # You can change this to your email

echo -e "${YELLOW}🌐 Setting up SSL for domain: $DOMAIN${NC}"

# Install certbot
echo -e "${YELLOW}📦 Installing certbot...${NC}"
apt-get update
apt-get install -y certbot python3-certbot-nginx

# Install nginx if not already installed
if ! command -v nginx &> /dev/null; then
    echo -e "${YELLOW}📦 Installing nginx...${NC}"
    apt-get install -y nginx
    systemctl enable nginx
    systemctl start nginx
fi

# Create nginx configuration
echo -e "${YELLOW}⚙️  Creating nginx configuration...${NC}"
cat > /etc/nginx/sites-available/sarathi << EOF
server {
    listen 80;
    server_name $DOMAIN;
    
    location / {
        proxy_pass http://localhost:8000;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }
}
EOF

# Enable the site
ln -sf /etc/nginx/sites-available/sarathi /etc/nginx/sites-enabled/
rm -f /etc/nginx/sites-enabled/default

# Test nginx configuration
nginx -t

# Reload nginx
systemctl reload nginx

# Obtain SSL certificate
echo -e "${YELLOW}🔐 Obtaining SSL certificate from Let's Encrypt...${NC}"
certbot --nginx -d $DOMAIN --email $EMAIL --agree-tos --non-interactive

# Create renewal script
echo -e "${YELLOW}📝 Setting up automatic renewal...${NC}"
cat > /etc/cron.d/certbot-renew << EOF
# Certbot renewal
0 12 * * * /usr/bin/certbot renew --quiet
EOF

# Test renewal
echo -e "${YELLOW}🧪 Testing certificate renewal...${NC}"
certbot renew --dry-run

echo -e "${GREEN}✅ SSL setup completed successfully!${NC}"
echo "=============================================="
echo -e "${GREEN}🌐 Your application is now available at:${NC}"
echo -e "${GREEN}   https://$DOMAIN${NC}"
echo -e "${GREEN}📖 API Documentation:${NC}"
echo -e "${GREEN}   https://$DOMAIN/docs${NC}"
echo -e "${GREEN}💚 Health Check:${NC}"
echo -e "${GREEN}   https://$DOMAIN/health${NC}"
echo ""
echo -e "${YELLOW}📝 SSL certificate will auto-renew every 60 days${NC}"
echo -e "${YELLOW}📝 You can manually renew with: certbot renew${NC}"
