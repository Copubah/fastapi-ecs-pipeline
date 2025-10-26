# Architecture Overview

This document describes the architecture of the FastAPI ECS Fargate application.

## High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                          Internet                                │
└─────────────────────┬───────────────────────────────────────────┘
                      │
┌─────────────────────▼───────────────────────────────────────────┐
│                Application Load Balancer                        │
│                    (Public Subnets)                            │
└─────────────────────┬───────────────────────────────────────────┘
                      │
┌─────────────────────▼───────────────────────────────────────────┐
│                  ECS Fargate Tasks                              │
│                  (Private Subnets)                             │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐            │
│  │   FastAPI   │  │   FastAPI   │  │   FastAPI   │            │
│  │ Container 1 │  │ Container 2 │  │ Container N │            │
│  └─────────────┘  └─────────────┘  └─────────────┘            │
└─────────────────────┬───────────────────────────────────────────┘
                      │
┌─────────────────────▼───────────────────────────────────────────┐
│                RDS PostgreSQL                                   │
│                (Private Subnets)                               │
└─────────────────────────────────────────────────────────────────┘
```

## Components

### 1. Networking Layer

VPC (Virtual Private Cloud)
- CIDR: 10.0.0.0/16
- Spans multiple Availability Zones for high availability

Public Subnets
- CIDR: 10.0.1.0/24, 10.0.2.0/24
- Hosts Application Load Balancer
- Has internet gateway access

Private Subnets
- CIDR: 10.0.10.0/24, 10.0.20.0/24
- Hosts ECS tasks and RDS instance
- Internet access via NAT gateways

NAT Gateways
- One per Availability Zone for redundancy
- Allows outbound internet access for private resources

### 2. Compute Layer

ECS Cluster
- Managed container orchestration
- Uses Fargate launch type (serverless)

ECS Service
- Maintains desired number of running tasks
- Integrates with Application Load Balancer
- Handles rolling deployments

ECS Tasks
- Run FastAPI application containers
- CPU: 256 units (0.25 vCPU)
- Memory: 512 MiB
- Auto-scaling based on CPU/memory utilization

### 3. Load Balancing

Application Load Balancer (ALB)
- Layer 7 load balancer
- Health checks on `/health` endpoint
- SSL termination (when configured)
- Distributes traffic across ECS tasks

Target Group
- Routes traffic to healthy ECS tasks
- Health check configuration:
  - Path: `/health`
  - Interval: 30 seconds
  - Timeout: 5 seconds
  - Healthy threshold: 2
  - Unhealthy threshold: 2

### 4. Data Layer

RDS PostgreSQL
- Managed database service
- Instance class: db.t3.micro (configurable)
- Multi-AZ deployment for high availability
- Automated backups with 7-day retention
- Encryption at rest enabled

Database Security
- Isolated in private subnets
- Security group allows access only from ECS tasks
- Credentials stored in AWS Systems Manager Parameter Store

### 5. Container Registry

Amazon ECR (Elastic Container Registry)
- Private Docker registry
- Image vulnerability scanning enabled
- Lifecycle policies for image cleanup
- Integration with GitHub Actions for CI/CD

### 6. Security

Security Groups
- ALB Security Group: Allows HTTP/HTTPS from internet
- ECS Security Group: Allows traffic from ALB on container port
- RDS Security Group: Allows PostgreSQL traffic from ECS

IAM Roles
- ECS Task Execution Role: Pulls images, writes logs
- ECS Task Role: Application-level permissions
- Least privilege principle applied

Secrets Management
- Database credentials in Systems Manager Parameter Store
- Environment variables for non-sensitive configuration
- No secrets in container images or code

### 7. Monitoring and Logging

CloudWatch Logs
- Centralized logging for all ECS tasks
- Log group: `/ecs/fastapi-ecs`
- Retention: 7 days (configurable)

CloudWatch Metrics
- ECS service metrics (CPU, memory, task count)
- ALB metrics (request count, latency, errors)
- RDS metrics (connections, CPU, storage)

Health Checks
- ALB health checks ensure traffic only goes to healthy tasks
- Container health checks detect application issues
- ECS service automatically replaces unhealthy tasks

## Data Flow

1. User Request: Client sends HTTP request to ALB
2. Load Balancing: ALB routes request to healthy ECS task
3. Application Processing: FastAPI application processes request
4. Database Query: Application queries PostgreSQL database
5. Response: Response flows back through ALB to client

## Scalability

Horizontal Scaling
- ECS service can scale tasks based on metrics
- ALB automatically includes new tasks in load balancing
- Database connections pooled and managed

Vertical Scaling
- Task CPU and memory can be adjusted
- RDS instance class can be upgraded
- No application code changes required

## High Availability

Multi-AZ Deployment
- Resources distributed across multiple Availability Zones
- RDS Multi-AZ for database failover
- ALB health checks ensure traffic routing to healthy instances

Fault Tolerance
- ECS service maintains desired task count
- Automatic task replacement on failure
- Database automated backups and point-in-time recovery

## Security Considerations

Network Security
- Private subnets for application and database tiers
- Security groups with minimal required access
- No direct internet access to application or database

Data Security
- Encryption in transit (HTTPS, database connections)
- Encryption at rest (RDS, EBS volumes)
- Secrets management with AWS Systems Manager

Access Control
- IAM roles with least privilege
- No hardcoded credentials
- Audit trail through CloudTrail

## Cost Optimization

## Compute Costs
- Fargate pricing based on actual resource usage
- Right-sizing of CPU and memory allocations
- Potential use of Fargate Spot for development environments

## Storage Costs
- RDS storage auto-scaling to avoid over-provisioning
- ECR lifecycle policies to clean up old images
- CloudWatch log retention policies

## Network Costs
- NAT gateway costs for outbound internet access
- Data transfer costs between AZs minimized by design