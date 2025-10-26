# Simplified ECS Service without ALB (for accounts with ALB restrictions)
resource "aws_ecs_service" "simple" {
  name            = "${var.project_name}-service-simple"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.app_simple.arn
  desired_count   = 1
  launch_type     = "FARGATE"

  network_configuration {
    security_groups  = [aws_security_group.ecs_tasks_simple.id]
    subnets          = aws_subnet.public[*].id
    assign_public_ip = true
  }

  tags = {
    Name        = "${var.project_name}-service-simple"
    Environment = var.environment
  }
}

# Simplified Task Definition without ALB dependency
resource "aws_ecs_task_definition" "app_simple" {
  family                   = "${var.project_name}-task-simple"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = var.fargate_cpu
  memory                   = var.fargate_memory
  execution_role_arn       = aws_iam_role.ecs_task_execution_role.arn
  task_role_arn           = aws_iam_role.ecs_task_role.arn

  container_definitions = jsonencode([
    {
      name  = "${var.project_name}-container-simple"
      image = "${aws_ecr_repository.app.repository_url}:latest"
      
      portMappings = [
        {
          containerPort = var.container_port
          hostPort      = var.container_port
          protocol      = "tcp"
        }
      ]

      environment = [
        {
          name  = "AWS_REGION"
          value = var.aws_region
        },
        {
          name  = "LOG_LEVEL"
          value = "INFO"
        }
      ]

      secrets = [
        {
          name      = "DATABASE_URL"
          valueFrom = aws_ssm_parameter.db_url.arn
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.ecs.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "ecs"
        }
      }

      healthCheck = {
        command     = ["CMD-SHELL", "curl -f http://localhost:${var.container_port}/health || exit 1"]
        interval    = 30
        timeout     = 5
        retries     = 3
        startPeriod = 60
      }
    }
  ])

  tags = {
    Name        = "${var.project_name}-task-definition-simple"
    Environment = var.environment
  }
}

# Security Group for ECS tasks (allows direct access)
resource "aws_security_group" "ecs_tasks_simple" {
  name_prefix = "${var.project_name}-ecs-simple-"
  vpc_id      = aws_vpc.main.id

  ingress {
    from_port   = var.container_port
    to_port     = var.container_port
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "${var.project_name}-ecs-simple-sg"
    Environment = var.environment
  }
}