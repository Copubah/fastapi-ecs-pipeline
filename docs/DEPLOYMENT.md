# Deployment Guide

This guide walks you through deploying the FastAPI application to AWS ECS Fargate.

## Prerequisites

1. AWS Account with appropriate permissions
2. AWS CLI installed and configured
3. Terraform installed (version >= 1.0)
4. Docker installed
5. GitHub repository with the code

## Step 1: Configure AWS Credentials

```bash
aws configure
```

Enter your AWS Access Key ID, Secret Access Key, and default region.

## Step 2: Set up GitHub Secrets

In your GitHub repository, go to Settings > Secrets and variables > Actions, and add:

- `AWS_ACCESS_KEY_ID`: Your AWS access key
- `AWS_SECRET_ACCESS_KEY`: Your AWS secret key
- `AWS_REGION`: Your AWS region (e.g., us-east-1)

## Step 3: Configure Terraform Variables

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with your desired configuration:

```hcl
aws_region = "us-east-1"
project_name = "my-fastapi-app"
environment = "production"
```

## Step 4: Deploy Infrastructure

```bash
terraform init
terraform plan
terraform apply
```

This will create:
- VPC with public and private subnets
- ECS cluster and Fargate service
- Application Load Balancer
- RDS PostgreSQL instance
- ECR repository
- Security groups and IAM roles

## Step 5: Initial Docker Image Push

After Terraform completes, push an initial Docker image:

```bash
# Get ECR repository URL from Terraform output
ECR_URL=$(terraform output -raw ecr_repository_url)

# Build and push image
docker build -t fastapi-app .
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin $ECR_URL
docker tag fastapi-app:latest $ECR_URL:latest
docker push $ECR_URL:latest
```

## Step 6: Update ECS Service

```bash
aws ecs update-service \
    --cluster fastapi-ecs-cluster \
    --service fastapi-ecs-service \
    --force-new-deployment
```

## Step 7: Verify Deployment

Get the ALB URL:

```bash
terraform output alb_url
```

Visit the URL to verify your application is running.

## Automated Deployments

Once set up, every push to the `main` branch will automatically:

1. Run tests
2. Build and push a new Docker image
3. Update the ECS service with the new image

## Monitoring

- Application Logs: CloudWatch Logs Group `/ecs/fastapi-ecs`
- Metrics: CloudWatch Metrics for ECS service
- Health Checks: ALB health checks on `/health` endpoint

## Troubleshooting

### ECS Service Won't Start

1. Check CloudWatch logs for container errors
2. Verify security group rules allow ALB to reach containers
3. Ensure database connection string is correct

### Database Connection Issues

1. Verify RDS instance is in the same VPC
2. Check security group allows connections from ECS tasks
3. Verify database credentials in Systems Manager Parameter Store

### ALB Health Check Failures

1. Ensure `/health` endpoint returns 200 status
2. Check container port configuration
3. Verify security groups allow traffic on container port

## Cost Optimization

- Use Fargate Spot for non-production environments
- Set appropriate RDS instance size
- Configure CloudWatch log retention
- Use ECR lifecycle policies to clean up old images

## Security Best Practices

- Store secrets in AWS Systems Manager Parameter Store
- Use least privilege IAM policies
- Keep containers in private subnets
- Enable VPC Flow Logs for network monitoring
- Regularly update base Docker images