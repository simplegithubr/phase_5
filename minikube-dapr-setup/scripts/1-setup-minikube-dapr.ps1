# Phase 5 Minikube + Dapr Setup Script
# Windows PowerShell

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Phase 5 Minikube + Dapr Setup" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Step 1: Check Prerequisites
Write-Host "Step 1: Checking Prerequisites..." -ForegroundColor Yellow
Write-Host ""

# Check Minikube
Write-Host "Checking Minikube..." -ForegroundColor White
$minikube = Get-Command minikube -ErrorAction SilentlyContinue
if (-not $minikube) {
    Write-Host "ERROR: Minikube not found. Please install Minikube first." -ForegroundColor Red
    Write-Host "Download from: https://minikube.sigs.k8s.io/docs/start/" -ForegroundColor Yellow
    exit 1
}
Write-Host "✓ Minikube found" -ForegroundColor Green

# Check kubectl
Write-Host "Checking kubectl..." -ForegroundColor White
$kubectl = Get-Command kubectl -ErrorAction SilentlyContinue
if (-not $kubectl) {
    Write-Host "ERROR: kubectl not found. Please install kubectl first." -ForegroundColor Red
    exit 1
}
Write-Host "✓ kubectl found" -ForegroundColor Green

# Check Docker
Write-Host "Checking Docker..." -ForegroundColor White
$docker = Get-Command docker -ErrorAction SilentlyContinue
if (-not $docker) {
    Write-Host "ERROR: Docker not found. Please install Docker Desktop first." -ForegroundColor Red
    exit 1
}
Write-Host "✓ Docker found" -ForegroundColor Green

# Check Dapr CLI
Write-Host "Checking Dapr CLI..." -ForegroundColor White
$dapr = Get-Command dapr -ErrorAction SilentlyContinue
if (-not $dapr) {
    Write-Host "ERROR: Dapr CLI not found. Installing Dapr CLI..." -ForegroundColor Yellow
    powershell -Command "iwr -useb https://raw.githubusercontent.com/dapr/cli/master/install/install.ps1 | iex"
    Write-Host "✓ Dapr CLI installed" -ForegroundColor Green
} else {
    Write-Host "✓ Dapr CLI found" -ForegroundColor Green
}

Write-Host ""
Write-Host "All prerequisites met!" -ForegroundColor Green
Write-Host ""

# Step 2: Start Minikube
Write-Host "Step 2: Starting Minikube..." -ForegroundColor Yellow
Write-Host ""

$minikubeStatus = minikube status 2>&1
if ($minikubeStatus -match "Running") {
    Write-Host "✓ Minikube already running" -ForegroundColor Green
} else {
    Write-Host "Starting Minikube with Docker driver..." -ForegroundColor White
    minikube start --driver=docker --memory=4096 --cpus=2
    if ($LASTEXITCODE -ne 0) {
        Write-Host "ERROR: Failed to start Minikube" -ForegroundColor Red
        exit 1
    }
    Write-Host "✓ Minikube started" -ForegroundColor Green
}

Write-Host ""

# Step 3: Install Dapr on Minikube
Write-Host "Step 3: Installing Dapr on Minikube..." -ForegroundColor Yellow
Write-Host ""

$daprPods = kubectl get pods -n dapr-system 2>&1
if ($daprPods -match "dapr-") {
    Write-Host "✓ Dapr already installed" -ForegroundColor Green
} else {
    Write-Host "Initializing Dapr on Kubernetes..." -ForegroundColor White
    dapr init -k
    if ($LASTEXITCODE -ne 0) {
        Write-Host "ERROR: Failed to initialize Dapr" -ForegroundColor Red
        exit 1
    }

    Write-Host "Waiting for Dapr pods to be ready..." -ForegroundColor White
    Start-Sleep -Seconds 30
    kubectl wait --for=condition=ready pod --all -n dapr-system --timeout=300s
    Write-Host "✓ Dapr installed and ready" -ForegroundColor Green
}

Write-Host ""

# Step 4: Verify Dapr Installation
Write-Host "Step 4: Verifying Dapr Installation..." -ForegroundColor Yellow
Write-Host ""

Write-Host "Dapr Control Plane Pods:" -ForegroundColor White
kubectl get pods -n dapr-system

Write-Host ""
Write-Host "✓ Dapr verification complete" -ForegroundColor Green
Write-Host ""

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Minikube + Dapr Setup Complete!" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Yellow
Write-Host "1. Build Docker images: .\scripts\build-images.ps1" -ForegroundColor White
Write-Host "2. Deploy Phase 5 services: .\scripts\deploy-phase5.ps1" -ForegroundColor White
Write-Host "3. Test deployment: .\scripts\test-phase5.ps1" -ForegroundColor White
Write-Host ""
