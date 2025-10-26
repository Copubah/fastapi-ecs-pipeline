#!/bin/bash

# Local development setup script
set -e

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}Setting up local development environment${NC}"

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    echo -e "${RED}Docker is not installed. Please install it first.${NC}"
    exit 1
fi

# Check if Docker Compose is installed
if ! command -v docker-compose &> /dev/null; then
    echo -e "${RED}Docker Compose is not installed. Please install it first.${NC}"
    exit 1
fi

# Start services
echo -e "${YELLOW}Starting local services with Docker Compose...${NC}"
docker-compose up -d

echo -e "${YELLOW}Waiting for services to be ready...${NC}"
sleep 10

# Check if services are running
if docker-compose ps | grep -q "Up"; then
    echo -e "${GREEN}Services are running successfully!${NC}"
    echo -e "${GREEN}FastAPI app: http://localhost:8000${NC}"
    echo -e "${GREEN}API docs: http://localhost:8000/docs${NC}"
    echo -e "${GREEN}PostgreSQL: localhost:5432${NC}"
else
    echo -e "${RED}Some services failed to start. Check logs with: docker-compose logs${NC}"
    exit 1
fi

echo -e "${YELLOW}To stop services, run: docker-compose down${NC}"
echo -e "${YELLOW}To view logs, run: docker-compose logs -f${NC}"