# Movie Theater - Start All Services Script (Windows PowerShell)
# This script starts PostgreSQL, RabbitMQ, and Booking Service using Docker

Write-Host "🎬 Starting Movie Theater System..." -ForegroundColor Green
Write-Host "==================================" -ForegroundColor Green

# Change to infra-service directory
Set-Location "$PSScriptRoot\..\infra-service"

# Check if Docker is running
try {
    docker info | Out-Null
    Write-Host "✅ Docker is running" -ForegroundColor Green
} catch {
    Write-Host "❌ Docker is not running. Please start Docker Desktop first." -ForegroundColor Red
    exit 1
}

# Stop and remove existing containers (if any)
Write-Host "🧹 Cleaning up existing containers..." -ForegroundColor Yellow
docker-compose down --volumes --remove-orphans

# Build and start all services
Write-Host "🚀 Building and starting all services..." -ForegroundColor Cyan
docker-compose up --build -d

# Wait for services to be ready
Write-Host "⏳ Waiting for services to be ready..." -ForegroundColor Yellow

# Wait for PostgreSQL
Write-Host "📦 Waiting for PostgreSQL..." -ForegroundColor Cyan
do {
    try {
        docker-compose exec -T postgres pg_isready -U postgres -d movie_theater_booking | Out-Null
        break
    } catch {
        Write-Host "   PostgreSQL is starting up..." -ForegroundColor Gray
        Start-Sleep -Seconds 2
    }
} while ($true)
Write-Host "✅ PostgreSQL is ready!" -ForegroundColor Green

# Wait for RabbitMQ
Write-Host "📡 Waiting for RabbitMQ..." -ForegroundColor Cyan
do {
    try {
        docker-compose exec -T rabbitmq rabbitmq-diagnostics -q ping | Out-Null
        break
    } catch {
        Write-Host "   RabbitMQ is starting up..." -ForegroundColor Gray
        Start-Sleep -Seconds 2
    }
} while ($true)
Write-Host "✅ RabbitMQ is ready!" -ForegroundColor Green

# Wait for Booking Service
Write-Host "🎫 Waiting for Booking Service..." -ForegroundColor Cyan
do {
    try {
        $response = Invoke-WebRequest -Uri "http://localhost:3000/health" -Method GET -TimeoutSec 5
        if ($response.StatusCode -eq 200) {
            break
        }
    } catch {
        Write-Host "   Booking Service is starting up..." -ForegroundColor Gray
        Start-Sleep -Seconds 3
    }
} while ($true)
Write-Host "✅ Booking Service is ready!" -ForegroundColor Green

Write-Host ""
Write-Host "🎉 All services are up and running!" -ForegroundColor Green
Write-Host "==================================" -ForegroundColor Green
Write-Host ""
Write-Host "📋 Service URLs:" -ForegroundColor Yellow
Write-Host "   🎫 Booking Service API: http://localhost:3000" -ForegroundColor White
Write-Host "   📚 API Documentation:   http://localhost:3000/api/docs" -ForegroundColor White
Write-Host "   🔍 Health Check:        http://localhost:3000/health" -ForegroundColor White
Write-Host "   📡 RabbitMQ Management:  http://localhost:15672 (admin/admin123)" -ForegroundColor White
Write-Host "   🗄️  PostgreSQL:          localhost:5432 (postgres/password)" -ForegroundColor White
Write-Host ""
Write-Host "📊 Useful Commands:" -ForegroundColor Yellow
Write-Host "   docker-compose logs -f                    # View all logs" -ForegroundColor White
Write-Host "   docker-compose logs -f booking-service    # View booking service logs" -ForegroundColor White
Write-Host "   docker-compose down                       # Stop all services" -ForegroundColor White
Write-Host "   docker-compose restart booking-service    # Restart booking service" -ForegroundColor White
Write-Host ""
Write-Host "🎬 Movie Theater System is ready for development!" -ForegroundColor Green

# Open browser tabs
Write-Host "🌐 Opening service URLs in browser..." -ForegroundColor Cyan
Start-Process "http://localhost:3000/api/docs"
Start-Process "http://localhost:15672"