# FastAPI ECS Fargate CI/CD Pipeline

## Project Overview

This project demonstrates a production-ready CI/CD pipeline for a FastAPI application deployed to AWS ECS Fargate using GitHub Actions. The application is containerized with Docker, uses PostgreSQL RDS for data persistence, and includes comprehensive infrastructure as code with Terraform.

## Architecture

```
┌─────────────────┐    ┌──────────────────┐    ┌─────────────────┐
│   GitHub Repo   │───▶│  GitHub Actions  │───▶│   AWS ECR       │
└─────────────────┘    └──────────────────┘    └─────────────────┘
                                │                        │
                                ▼                        │
┌─────────────────┐    ┌──────────────────┐             │
│   CloudWatch    │◀───│   ECS Fargate    │◀────────────┘
└─────────────────┘    └──────────────────┘
                                │
                                ▼
┌─────────────────┐    ┌──────────────────┐
│   RDS PostgreSQL│◀───│  Application LB  │
└─────────────────┘    └──────────────────┘
```

## Tech Stack

- Backend: FastAPI (Python)
- Database: PostgreSQL (AWS RDS)
- Containerization: Docker
- Container Registry: AWS ECR
- Compute: AWS ECS Fargate
- Load Balancer: Application Load Balancer
- Infrastructure: Terraform
- CI/CD: GitHub Actions
- Monitoring: AWS CloudWatch

## Prerequisites

- AWS Account with appropriate permissions
- GitHub repository
- Docker installed locally
- Terraform installed locally
- AWS CLI configured

## Quick Start

1. Clone this repository
2. Configure AWS credentials in GitHub Secrets
3. Update Terraform variables in `terraform/variables.tf`
4. Push to main branch to trigger deployment

Note: GitHub Actions CI/CD pipeline is configured and ready to deploy.

## Environment Variables

### GitHub Secrets Required

```
AWS_ACCESS_KEY_ID
AWS_SECRET_ACCESS_KEY
AWS_REGION
ECR_REPOSITORY
DATABASE_URL
```

### Application Environment Variables

- `DATABASE_URL`: PostgreSQL connection string
- `AWS_REGION`: AWS region for deployment
- `LOG_LEVEL`: Application log level (INFO, DEBUG, ERROR)

## Deployment Instructions

### 1. Infrastructure Setup

```bash
cd terraform
terraform init
terraform plan
terraform apply
```

### 2. Manual First Deployment

```bash
# Build and push initial image
docker build -t fastapi-app .
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <account-id>.dkr.ecr.us-east-1.amazonaws.com
docker tag fastapi-app:latest <account-id>.dkr.ecr.us-east-1.amazonaws.com/fastapi-app:latest
docker push <account-id>.dkr.ecr.us-east-1.amazonaws.com/fastapi-app:latest
```

### 3. Automated Deployments

All subsequent deployments happen automatically via GitHub Actions when pushing to the main branch.

## Testing

Run tests locally:
```bash
pip install -r requirements-dev.txt
pytest
```

## Monitoring

- Application Logs: CloudWatch Logs
- Metrics: CloudWatch Metrics
- Health Checks: ALB health checks on `/health` endpoint

## Cost Optimization

- Uses Fargate Spot for non-production environments
- RDS instance sized appropriately for development
- CloudWatch log retention set to 7 days

## Security Features

- Private subnets for ECS tasks and RDS
- Security groups with minimal required access
- Secrets managed via AWS Systems Manager Parameter Store
- Container runs as non-root user

## What I Learned

- Infrastructure as Code best practices with Terraform
- Container orchestration with ECS Fargate
- CI/CD pipeline design and implementation
- AWS networking and security configurations
- Production-ready FastAPI application structure

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request

## License

MIT License - see LICENSE file for details