#!/bin/bash
# Complete Phase 5 Setup Script
# This script performs all setup steps in one go

set -e  # Exit on error

echo "=========================================="
echo "Phase 5 Complete Setup"
echo "=========================================="
echo ""

# Step 1: Build images
echo "Step 1/4: Building Docker images..."
./build_phase5_images.sh
echo ""

# Step 2: Create network
echo "Step 2/4: Creating Docker network..."
docker network create todo-network 2>/dev/null || echo "Network already exists"
echo ""

# Step 3: Start services
echo "Step 3/4: Starting services with Docker Compose..."
docker-compose -f docker-compose.phase5.yml up -d
echo ""

# Step 4: Wait for services to be ready
echo "Step 4/4: Waiting for services to be ready..."
sleep 10

# Verify services
echo ""
echo "=========================================="
echo "Verification"
echo "=========================================="
./verify_phase5.sh

echo ""
echo "=========================================="
echo "Phase 5 Setup Complete!"
echo "=========================================="
echo ""
echo "Next steps:"
echo "  1. View logs: docker-compose -f docker-compose.phase5.yml logs -f"
echo "  2. Test by creating a task in Phase 4"
echo "  3. Check audit logs: curl http://localhost:8003/audit-logs"
echo ""
echo "Documentation:"
echo "  - Quick Start: PHASE5_QUICKSTART.md"
echo "  - Full Docs: PHASE5_README.md"
echo "  - Architecture: PHASE5_ARCHITECTURE.txt"
