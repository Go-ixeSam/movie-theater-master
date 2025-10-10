#!/bin/bash

# Movie Theater - Start All Services Script
# This script starts PostgreSQL, RabbitMQ, and Booking Service using Docker

set -e

echo "🎬 Starting Movie Theater System..."
echo "=================================="

# Change to infra-service directory
cd "$(dirname "$0")/../infra-service"

# Check if Docker is running
if ! docker info >/dev/null 2>&1; then
    echo "❌ Docker is not running. Please start Docker Desktop first."
    exit 1
fi

# Stop and remove existing containers (if any)
echo "🧹 Cleaning up existing containers..."
docker-compose down --volumes --remove-orphans

# Build and start all services
echo "🚀 Building and starting all services..."
docker-compose up --build -d

# Wait for services to be ready
echo "⏳ Waiting for services to be ready..."

# Wait for PostgreSQL
echo "📦 Waiting for PostgreSQL..."
until docker-compose exec -T postgres pg_isready -U postgres -d movie_theater_booking; do
    echo "   PostgreSQL is starting up..."
    sleep 2
done
echo "✅ PostgreSQL is ready!"

# Wait for RabbitMQ
echo "📡 Waiting for RabbitMQ..."
until docker-compose exec -T rabbitmq rabbitmq-diagnostics -q ping; do
    echo "   RabbitMQ is starting up..."
    sleep 2
done
echo "✅ RabbitMQ is ready!"

# Wait for Booking Service
echo "🎫 Waiting for Booking Service..."
until curl -f http://localhost:3000/health >/dev/null 2>&1; do
    echo "   Booking Service is starting up..."
    sleep 3
done
echo "✅ Booking Service is ready!"

echo ""
echo "🎉 All services are up and running!"
echo "=================================="
echo ""
echo "📋 Service URLs:"
echo "   🎫 Booking Service API: http://localhost:3000"
echo "   📚 API Documentation:   http://localhost:3000/api/docs"
echo "   🔍 Health Check:        http://localhost:3000/health"
echo "   📡 RabbitMQ Management:  http://localhost:15672 (admin/admin123)"
echo "   🗄️  PostgreSQL:          localhost:5432 (postgres/password)"
echo ""
echo "📊 Useful Commands:"
echo "   docker-compose logs -f                    # View all logs"
echo "   docker-compose logs -f booking-service    # View booking service logs"
echo "   docker-compose down                       # Stop all services"
echo "   docker-compose restart booking-service    # Restart booking service"
echo ""
echo "🎬 Movie Theater System is ready for development!"