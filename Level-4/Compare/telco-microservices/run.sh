#!/bin/bash

# Telco Microservices - Quick Start Script

set -e

echo "=================================================="
echo "Telco Billing Microservices - Docker Compose"
echo "Migrated from Mainframe COBOL/CICS/DB2"
echo "=================================================="
echo ""

case "${1:-start}" in
  start)
    echo "Starting all services..."
    docker-compose up -d --build
    echo ""
    echo "✅ Services started successfully!"
    echo ""
    echo "Service URLs:"
    echo "  - Subscriber Service: http://localhost:8081"
    echo "  - Billing Service:    http://localhost:8082"
    echo "  - Payment Service:    http://localhost:8083"
    echo "  - Rate Plan Service:  http://localhost:8084"
    echo "  - PostgreSQL:         localhost:5432"
    echo ""
    echo "Health Checks:"
    echo "  - http://localhost:8081/actuator/health"
    echo "  - http://localhost:8082/actuator/health"
    echo "  - http://localhost:8083/actuator/health"
    echo "  - http://localhost:8084/actuator/health"
    echo ""
    echo "View logs: docker-compose logs -f"
    ;;
  
  stop)
    echo "Stopping all services..."
    docker-compose down
    echo "✅ Services stopped"
    ;;
  
  restart)
    echo "Restarting all services..."
    docker-compose restart
    echo "✅ Services restarted"
    ;;
  
  clean)
    echo "Stopping services and removing volumes..."
    docker-compose down -v
    echo "✅ Clean complete"
    ;;
  
  logs)
    docker-compose logs -f
    ;;
  
  status)
    docker-compose ps
    ;;
  
  test)
    echo "Testing API endpoints..."
    echo ""
    echo "1. Testing Subscriber Service..."
    curl -s http://localhost:8081/actuator/health | grep -q "UP" && echo "✅ Subscriber Service: UP" || echo "❌ Subscriber Service: DOWN"
    
    echo "2. Testing Billing Service..."
    curl -s http://localhost:8082/actuator/health | grep -q "UP" && echo "✅ Billing Service: UP" || echo "❌ Billing Service: DOWN"
    
    echo "3. Testing Payment Service..."
    curl -s http://localhost:8083/actuator/health | grep -q "UP" && echo "✅ Payment Service: UP" || echo "❌ Payment Service: DOWN"
    
    echo "4. Testing Rate Plan Service..."
    curl -s http://localhost:8084/actuator/health | grep -q "UP" && echo "✅ Rate Plan Service: UP" || echo "❌ Rate Plan Service: DOWN"
    
    echo ""
    echo "5. Fetching sample subscriber..."
    curl -s http://localhost:8081/api/subscribers/15551234567 && echo ""
    
    echo ""
    echo "6. Fetching rate plans..."
    curl -s http://localhost:8084/api/rate-plans && echo ""
    ;;
  
  *)
    echo "Usage: $0 {start|stop|restart|clean|logs|status|test}"
    echo ""
    echo "Commands:"
    echo "  start   - Build and start all services (default)"
    echo "  stop    - Stop all services"
    echo "  restart - Restart all services"
    echo "  clean   - Stop services and remove volumes"
    echo "  logs    - View service logs (follow mode)"
    echo "  status  - Show service status"
    echo "  test    - Test all API endpoints"
    exit 1
    ;;
esac
