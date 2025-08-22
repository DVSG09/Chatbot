# DigitalOcean Deployment Guide for Sarathi Chatbot

This guide will help you deploy the Sarathi Chatbot to DigitalOcean using Docker containers.

## Prerequisites

1. **DigitalOcean Account**: Sign up at [digitalocean.com](https://digitalocean.com)
2. **Domain Name**: A domain name pointing to your DigitalOcean droplet
3. **SSH Key**: Add your SSH key to DigitalOcean
4. **doctl CLI**: Install the DigitalOcean CLI tool

## Quick Deployment (Automated)

### Step 1: Install doctl CLI

**macOS:**
```bash
brew install doctl
```

**Linux:**
```bash
snap install doctl
```

**Windows:**
Download from [doctl releases](https://github.com/digitalocean/doctl/releases)

### Step 2: Authenticate with DigitalOcean

```bash
doctl auth init
```

### Step 3: Add your SSH key to DigitalOcean

```bash
# List your SSH keys
doctl compute ssh-key list

# If you need to add a new key
doctl compute ssh-key import my-key --public-key-file ~/.ssh/id_rsa.pub
```

### Step 4: Update the deployment script

Edit `deploy-digitalocean.sh` and update the SSH key ID:

```bash
SSH_KEY_ID="your-ssh-key-id-here"
```

### Step 5: Run the deployment script

```bash
cd sarathi-backend/sarathi
chmod +x deploy-digitalocean.sh
./deploy-digitalocean.sh
```

## Manual Deployment

### Step 1: Create a DigitalOcean Droplet

1. Go to DigitalOcean Dashboard
2. Click "Create" → "Droplets"
3. Choose configuration:
   - **Image**: Ubuntu 22.04 LTS
   - **Size**: Basic → 2GB RAM / 1 vCPU ($12/month)
   - **Region**: Choose closest to your users
   - **Authentication**: SSH Key
   - **Name**: sarathi-chatbot

### Step 2: Connect to your droplet

```bash
ssh root@your-droplet-ip
```

### Step 3: Install Docker and Docker Compose

```bash
# Update system
apt-get update && apt-get upgrade -y

# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh

# Install Docker Compose
curl -L "https://github.com/docker/compose/releases/download/v2.20.0/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose
```

### Step 4: Create application directory

```bash
mkdir -p /opt/sarathi
cd /opt/sarathi
```

### Step 5: Upload your application files

From your local machine:

```bash
scp -r sarathi-backend/sarathi/* root@your-droplet-ip:/opt/sarathi/
```

### Step 6: Deploy the application

```bash
cd /opt/sarathi
docker-compose up --build -d
```

### Step 7: Verify deployment

```bash
# Check if container is running
docker ps

# Check logs
docker-compose logs -f

# Test the application
curl http://localhost/health
```

## Setting up SSL/HTTPS

### Option 1: Using the SSL setup script

```bash
# On your droplet
chmod +x setup-ssl.sh
./setup-ssl.sh your-domain.com
```

### Option 2: Manual SSL setup

1. **Install certbot:**
   ```bash
   apt-get install -y certbot python3-certbot-nginx
   ```

2. **Install nginx:**
   ```bash
   apt-get install -y nginx
   ```

3. **Configure nginx:**
   ```bash
   # Copy the nginx configuration
   cp nginx.conf /etc/nginx/sites-available/sarathi
   
   # Update the domain name in the config
   sed -i 's/your-domain.com/your-actual-domain.com/g' /etc/nginx/sites-available/sarathi
   
   # Enable the site
   ln -sf /etc/nginx/sites-available/sarathi /etc/nginx/sites-enabled/
   rm -f /etc/nginx/sites-enabled/default
   
   # Test and reload nginx
   nginx -t
   systemctl reload nginx
   ```

4. **Obtain SSL certificate:**
   ```bash
   certbot --nginx -d your-domain.com --email your-email@domain.com --agree-tos --non-interactive
   ```

## Domain Configuration

1. **Point your domain to the droplet:**
   - Go to your domain registrar
   - Add an A record pointing to your droplet's IP address
   - Example: `@` → `your-droplet-ip`

2. **Wait for DNS propagation** (can take up to 48 hours)

## Monitoring and Maintenance

### View application logs

```bash
# View real-time logs
docker-compose logs -f

# View specific service logs
docker-compose logs -f sarathi
```

### Update the application

```bash
# Pull latest code
git pull

# Rebuild and restart
docker-compose down
docker-compose up --build -d
```

### Backup data

```bash
# Backup the database
docker exec sarathi_sarathi_1 sqlite3 /app/data/sarathi_feed.db ".backup /app/data/backup_$(date +%Y%m%d_%H%M%S).db"

# Copy backup from container
docker cp sarathi_sarathi_1:/app/data/backup_*.db ./
```

### Monitor system resources

```bash
# Check container resource usage
docker stats

# Check disk usage
df -h

# Check memory usage
free -h
```

## Troubleshooting

### Application won't start

```bash
# Check container logs
docker-compose logs

# Check if port 8000 is available
netstat -tlnp | grep :8000

# Restart the container
docker-compose restart
```

### SSL certificate issues

```bash
# Check certificate status
certbot certificates

# Renew certificate manually
certbot renew

# Check nginx configuration
nginx -t
```

### Database issues

```bash
# Check database file permissions
ls -la /opt/sarathi/data/

# Access database directly
docker exec -it sarathi_sarathi_1 sqlite3 /app/data/sarathi_feed.db
```

## Cost Optimization

### Recommended droplet sizes:

- **Development/Testing**: s-1vcpu-1gb ($6/month)
- **Production (Low traffic)**: s-2vcpu-2gb ($12/month)
- **Production (High traffic)**: s-2vcpu-4gb ($24/month)

### Enable DigitalOcean monitoring:

1. Go to your droplet in DigitalOcean dashboard
2. Click "Monitoring" tab
3. Enable monitoring for $5/month

## Security Best Practices

1. **Firewall setup:**
   ```bash
   ufw allow ssh
   ufw allow 80
   ufw allow 443
   ufw enable
   ```

2. **Regular updates:**
   ```bash
   apt-get update && apt-get upgrade -y
   ```

3. **Backup strategy:**
   - Set up automated backups using DigitalOcean's backup feature
   - Regularly backup your database and configuration files

4. **Monitoring:**
   - Set up alerts for high CPU/memory usage
   - Monitor application logs for errors

## Support

If you encounter issues:

1. Check the application logs: `docker-compose logs`
2. Verify the health endpoint: `curl http://your-domain.com/health`
3. Check DigitalOcean's status page for any outages
4. Review the main README.md for application-specific troubleshooting

## Next Steps

After successful deployment:

1. **Set up monitoring** with DigitalOcean's monitoring service
2. **Configure backups** for your data
3. **Set up CI/CD** for automated deployments
4. **Add a CDN** for better performance
5. **Set up load balancing** if you need high availability
