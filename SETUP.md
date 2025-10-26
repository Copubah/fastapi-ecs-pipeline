# Complete Setup Guide

This guide will walk you through setting up the entire FastAPI ECS Fargate CI/CD pipeline from scratch.

## Prerequisites

Before starting, ensure you have:

- AWS Account with administrative access
- GitHub account
- Local development environment (Linux/macOS/WSL)

## Step 1: Install Required Tools

### AWS CLI
```bash
# Linux/macOS
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install

# Verify installation
aws --version
```

### Terraform
```bash
# Linux
wget https://releases.hashicorp.com/terraform/1.6.0/terraform_1.6.0_linux_amd64.zip
unzip terraform_1.6.0_linux_amd64.zip
sudo mv terraform /usr/local/bin/

# Verify installation
terraform --version
```

### Docker
```bash
# Ubuntu/Debian
sudo apt-get update
sudo apt-get install docker.io docker-compose
sudo usermod -aG docker $USER

# Verify installation (after logout/login)
docker --version
docker-compose --version
```

## Step 2: Clone and Setup Repository

```bash
# Clone your repository (replace with your repo URL)
git clone https://github.com/yourusername/fastapi-ecs-pipeline.git
cd fastapi-ecs-pipeline

# Make scripts executable
chmod +x scripts/*.sh
```

## Step 3: Configure AWS

```bash
# Configure AWS CLI
aws configure

# Test AWS access
aws sts get-caller-identity
```

## Step 4: Configure Terraform

```bash
cd terraform

# Copy and edit variables
cp terraform.tfvars.example terraform.tfvars

# Edit terraform.tfvars with your preferences
nano terraform.tfvars
```

Example `terraform.tfvars`:
```hcl
aws_region = "us-east-1"
project_name = "my-fastapi-app"
environment = "production"
vpc_cidr = "10.0.0.0/16"
public_subnet_cidrs = ["10.0.1.0/24", "10.0.2.0/24"]
private_subnet_cidrs = ["10.0.10.0/24", "10.0.20.0/24"]
db_instance_class = "db.t3.micro"
app_count = 2
```

## Step 5: Deploy Infrastructure

```bash
# Initialize Terraform
terraform init

# Review the plan
terraform plan

# Apply the configuration
terraform apply
```

This will take 10-15 minutes to complete.

## Step 6: Configure GitHub Secrets

In your GitHub repository:

1. Go to Settings → Secrets and variables → Actions
2. Add the following secrets:

```
AWS_ACCESS_KEY_ID: Your AWS access key
AWS_SECRET_ACCESS_KEY: Your AWS secret key
AWS_REGION: Your AWS region (e.g., us-east-1)
```

## Step 7: Initial Docker Image Push

```bash
# Get ECR repository URL
cd terraform
ECR_URL=$(terraform output -raw ecr_repository_url)
echo "ECR URL: $ECR_URL"

# Return to project root
cd ..

# Build and push initial image
docker build -t fastapi-app .
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin $ECR_URL
docker tag fastapi-app:latest $ECR_URL:latest
docker push $ECR_URL:latest
```

## Step 8: Update GitHub Actions Workflow

Edit `.github/workflows/deploy.yml` and update these environment variables to match your Terraform configuration:

```yaml
env:
  AWS_REGION: us-east-1  # Your AWS region
  ECR_REPOSITORY: my-fastapi-app-app  # Your project name + "-app"
  ECS_SERVICE: my-fastapi-app-service  # Your project name + "-service"
  ECS_CLUSTER: my-fastapi-app-cluster  # Your project name + "-cluster"
  ECS_TASK_DEFINITION: my-fastapi-app-task  # Your project name + "-task"
  CONTAINER_NAME: my-fastapi-app-container  # Your project name + "-container"
```

## Step 9: Test Local Development

```bash
# Start local development environment
./scripts/local-dev.sh

# Test the application
curl http://localhost:8000
curl http://localhost:8000/health

# View API documentation
open http://localhost:8000/docs

# Stop local environment
docker-compose down
```

## Step 10: Test Deployment

```bash
# Push to main branch to trigger deployment
git add .
git commit -m "Initial deployment"
git push origin main
```

Monitor the GitHub Actions workflow in your repository's Actions tab.

## Step 11: Verify Production Deployment

```bash
# Get ALB URL
cd terraform
ALB_URL=$(terraform output -raw alb_url)
echo "Application URL: $ALB_URL"

# Test the production application
curl $ALB_URL
curl $ALB_URL/health
```

## Step 12: Monitor Your Application

### CloudWatch Logs
```bash
# View application logs
aws logs describe-log-groups --log-group-name-prefix "/ecs/"
aws logs tail /ecs/my-fastapi-app --follow
```

### ECS Service Status
```bash
# Check ECS service status
aws ecs describe-services \
    --cluster my-fastapi-app-cluster \
    --services my-fastapi-app-service
```

### Database Connection
```bash
# Test database connectivity (from within VPC)
aws rds describe-db-instances --db-instance-identifier my-fastapi-app-db
```

## Troubleshooting

### Common Issues

1. Terraform Apply Fails
- Check AWS credentials and permissions
- Verify region availability for chosen services
- Check for resource limits in your AWS account

2. Docker Push Fails
- Ensure ECR repository exists
- Check AWS CLI authentication
- Verify Docker is running

3. ECS Tasks Won't Start
- Check CloudWatch logs for container errors
- Verify security group rules
- Check database connection string

4. ALB Health Checks Fail
- Ensure `/health` endpoint returns 200
- Check security group allows ALB → ECS communication
- Verify container port configuration

5. GitHub Actions Fails
- Check GitHub secrets are set correctly
- Verify AWS permissions for GitHub Actions
- Check workflow file syntax

### Useful Commands

```bash
# Check ECS service events
aws ecs describe-services \
    --cluster my-fastapi-app-cluster \
    --services my-fastapi-app-service \
    --query 'services[0].events'

# View CloudWatch logs
aws logs tail /ecs/my-fastapi-app --follow

# Check ALB target health
aws elbv2 describe-target-health \
    --target-group-arn $(aws elbv2 describe-target-groups \
        --names my-fastapi-app-tg \
        --query 'TargetGroups[0].TargetGroupArn' \
        --output text)

# Force new ECS deployment
aws ecs update-service \
    --cluster my-fastapi-app-cluster \
    --service my-fastapi-app-service \
    --force-new-deployment
```

## Next Steps

1. Set up monitoring alerts in CloudWatch
2. Configure SSL certificate for HTTPS
3. Set up custom domain with Route 53
4. Implement auto-scaling policies
5. Add more comprehensive tests
6. Set up staging environment

## Cost Estimation

Approximate monthly costs for this setup:

- ECS Fargate: $15-30 (2 tasks, 0.25 vCPU, 0.5 GB RAM)
- RDS t3.micro: $15-20
- ALB: $20-25
- NAT Gateway: $45-50 (2 gateways)
- Data Transfer: $5-10
- CloudWatch Logs: $2-5

Total: ~$100-140/month

To reduce costs:
- Use single NAT gateway for development
- Use RDS t3.micro or t4g.micro
- Set CloudWatch log retention to 7 days
- Consider Fargate Spot for non-production

## Security Checklist

- [ ] Database in private subnets
- [ ] No hardcoded secrets in code
- [ ] Security groups follow least privilege
- [ ] RDS encryption enabled
- [ ] CloudTrail logging enabled
- [ ] Regular security updates for base images
- [ ] IAM roles with minimal permissions

Congratulations! You now have a production-ready FastAPI application with CI/CD pipeline on AWS ECS Fargate.