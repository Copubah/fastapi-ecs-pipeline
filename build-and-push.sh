#!/bin/bash

# Build and Push Docker Image to ECR
set -e

# Configuration
ECR_REPOSITORY_URL="275415895417.dkr.ecr.us-east-1.amazonaws.com/fastapi-ecs-app"
AWS_REGION="us-east-1"

echo "Building and pushing Docker image to ECR..."

# Login to ECR
echo "Logging in to ECR..."
aws ecr get-login-password --region $AWS_REGION | docker login --username AWS --password-stdin $ECR_REPOSITORY_URL

# Build the image
echo "Building Docker image..."
docker build -t fastapi-ecs-app .

# Tag the image
echo "Tagging image..."
docker tag fastapi-ecs-app:latest $ECR_REPOSITORY_URL:latest

# Push the image
echo "Pushing image to ECR..."
docker push $ECR_REPOSITORY_URL:latest

echo "Image pushed successfully!"
echo "ECR Repository: $ECR_REPOSITORY_URL"

# Update ECS service to use new image
echo "Updating ECS service..."
aws ecs update-service \
    --cluster fastapi-ecs-cluster \
    --service fastapi-ecs-service-simple \
    --force-new-deployment \
    --region $AWS_REGION

echo "ECS service update initiated!"
echo "Check the ECS console to monitor the deployment."