#!/bin/bash

# Deployment script for FastAPI ECS application
set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
AWS_REGION=${AWS_REGION:-us-east-1}
PROJECT_NAME=${PROJECT_NAME:-fastapi-ecs}
ENVIRONMENT=${ENVIRONMENT:-dev}

echo -e "${GREEN}Starting deployment for ${PROJECT_NAME} in ${ENVIRONMENT} environment${NC}"

# Check if AWS CLI is installed
if ! command -v aws &> /dev/null; then
    echo -e "${RED}AWS CLI is not installed. Please install it first.${NC}"
    exit 1
fi

# Check if Terraform is installed
if ! command -v terraform &> /dev/null; then
    echo -e "${RED}Terraform is not installed. Please install it first.${NC}"
    exit 1
fi

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    echo -e "${RED}Docker is not installed. Please install it first.${NC}"
    exit 1
fi

# Check AWS credentials
echo -e "${YELLOW}Checking AWS credentials...${NC}"
if ! aws sts get-caller-identity &> /dev/null; then
    echo -e "${RED}AWS credentials not configured. Please run 'aws configure' first.${NC}"
    exit 1
fi

# Deploy infrastructure
echo -e "${YELLOW}Deploying infrastructure with Terraform...${NC}"
cd terraform

if [ ! -f "terraform.tfvars" ]; then
    echo -e "${RED}terraform.tfvars not found. Please copy terraform.tfvars.example and update values.${NC}"
    exit 1
fi

terraform init
terraform plan
terraform apply -auto-approve

# Get ECR repository URL
ECR_REPOSITORY_URL=$(terraform output -raw ecr_repository_url)
echo -e "${GREEN}ECR Repository URL: ${ECR_REPOSITORY_URL}${NC}"

cd ..

# Build and push Docker image
echo -e "${YELLOW}Building and pushing Docker image...${NC}"

# Login to ECR
aws ecr get-login-password --region $AWS_REGION | docker login --username AWS --password-stdin $ECR_REPOSITORY_URL

# Build image
docker build -t $PROJECT_NAME .

# Tag and push image
docker tag $PROJECT_NAME:latest $ECR_REPOSITORY_URL:latest
docker push $ECR_REPOSITORY_URL:latest

echo -e "${GREEN}Docker image pushed successfully!${NC}"

# Update ECS service
echo -e "${YELLOW}Updating ECS service...${NC}"
aws ecs update-service \
    --cluster ${PROJECT_NAME}-cluster \
    --service ${PROJECT_NAME}-service \
    --force-new-deployment \
    --region $AWS_REGION

echo -e "${GREEN}ECS service update initiated!${NC}"

# Get ALB URL
ALB_URL=$(cd terraform && terraform output -raw alb_url)
echo -e "${GREEN}Application will be available at: ${ALB_URL}${NC}"

echo -e "${GREEN}Deployment completed successfully!${NC}"
echo -e "${YELLOW}Note: It may take a few minutes for the new deployment to be fully available.${NC}"