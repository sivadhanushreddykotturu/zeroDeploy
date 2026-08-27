# blue-green zero downtime deploy script for local testing

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "Starting Blue-Green Zero-Downtime Deploy" -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan

# check which container is active from nginx config
$confPath = "./nginx/nginx.conf"
$confContent = Get-Content -Raw -Path $confPath

if ($confContent -match "server app-blue:3000;") {
    $activeColor = "blue"
    $targetColor = "green"
    $targetPort = 3002
    $targetContainer = "app-green"
    $oldContainer = "app-blue"
} else {
    $activeColor = "green"
    $targetColor = "blue"
    $targetPort = 3001
    $targetContainer = "app-blue"
    $oldContainer = "app-green"
}

Write-Host ">> Current Active Color : $activeColor" -ForegroundColor Yellow
Write-Host ">> Target Release Color : $targetColor (Port: $targetPort)" -ForegroundColor Yellow

# build and run the candidate container
Write-Host ">> Building and starting $targetContainer..." -ForegroundColor Yellow
docker compose up -d --build --no-deps $targetContainer

# poll health check until ready
Write-Host ">> Running health checks against target container on port $targetPort..." -ForegroundColor Yellow
$maxRetries = 10
$retryCount = 0
$healthy = $false

while ($retryCount -lt $maxRetries) {
    $retryCount++
    Write-Host "   Attempt $retryCount/$maxRetries: Checking http://localhost:$targetPort/health..."
    try {
        $response = Invoke-RestMethod -Uri "http://localhost:$targetPort/health" -Method Get -TimeoutSec 2 -ErrorAction Stop
        if ($response.status -eq "healthy") {
            Write-Host ">> ✔ Target container is HEALTHY (HTTP 200 OK)!" -ForegroundColor Green
            $healthy = $true
            break
        }
    } catch {
        # ignore error while container is still starting up
    }
    Start-Sleep -Seconds 2
}

# traffic switch or rollback
if ($healthy) {
    Write-Host ">> Switching Nginx upstream to $targetContainer..." -ForegroundColor Yellow
    if ($targetColor -eq "green") {
        $newContent = $confContent -replace "server app-blue:3000;", "server app-green:3000;"
    } else {
        $newContent = $confContent -replace "server app-green:3000;", "server app-blue:3000;"
    }
    Set-Content -Path $confPath -Value $newContent -NoNewline

    # smooth reload nginx
    Write-Host ">> Reloading Nginx configuration..." -ForegroundColor Yellow
    docker exec nginx-proxy nginx -s reload

    Write-Host ">> Successfully switched traffic to $targetColor!" -ForegroundColor Green

    # stop old container to save resources
    Write-Host ">> Stopping previous container ($oldContainer)..." -ForegroundColor Yellow
    docker stop $oldContainer | Out-Null

    Write-Host "==========================================" -ForegroundColor Green
    Write-Host "✔ Deployment Completed with ZERO Downtime!" -ForegroundColor Green
    Write-Host "==========================================" -ForegroundColor Green
} else {
    Write-Host "==========================================" -ForegroundColor Red
    Write-Host "✖ Health check FAILED for $targetContainer!" -ForegroundColor Red
    # candidate failed - rollback and keep old container running
    Write-Host ">> Initiating ROLLBACK..." -ForegroundColor Red
    docker stop $targetContainer | Out-Null
    Write-Host ">> $oldContainer remains LIVE. No user traffic was affected." -ForegroundColor Yellow
    Write-Host "==========================================" -ForegroundColor Red
    exit 1
}
