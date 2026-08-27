#!/usr/bin/env bash
set -e

# zero-downtime blue/green deployment script
echo "=========================================="
echo "Starting Blue-Green Zero-Downtime Deploy"
echo "=========================================="

# check which environment is currently running from nginx.conf
CURRENT_CONF="./nginx/nginx.conf"

if grep -q "server app-blue:3000;" "$CURRENT_CONF"; then
    ACTIVE_COLOR="blue"
    TARGET_COLOR="green"
    TARGET_PORT=3002
    TARGET_CONTAINER="app-green"
    OLD_CONTAINER="app-blue"
else
    ACTIVE_COLOR="green"
    TARGET_COLOR="blue"
    TARGET_PORT=3001
    TARGET_CONTAINER="app-blue"
    OLD_CONTAINER="app-green"
fi

echo ">> Current Active Color : $ACTIVE_COLOR"
echo ">> Target Release Color : $TARGET_COLOR (Port: $TARGET_PORT)"

# build and run the target container first
echo ">> Building and starting $TARGET_CONTAINER..."
docker compose up -d --build --no-deps "$TARGET_CONTAINER"

# polling health check to make sure new container is ready
echo ">> Running health checks against target container on port $TARGET_PORT..."
MAX_RETRIES=10
RETRY_COUNT=0
HEALTHY=false

while [ $RETRY_COUNT -lt $MAX_RETRIES ]; do
    RETRY_COUNT=$((RETRY_COUNT + 1))
    echo "   Attempt $RETRY_COUNT/$MAX_RETRIES: Checking http://localhost:$TARGET_PORT/health..."
    
    # check http status code with curl
    HTTP_STATUS=$(curl -s -o /dev/null -w "%{http_code}" "http://localhost:$TARGET_PORT/health" || echo "000")

    if [ "$HTTP_STATUS" -eq 200 ]; then
        echo ">> ✔ Target container is HEALTHY (HTTP 200 OK)!"
        HEALTHY=true
        break
    fi

    echo "   Target container not ready yet. Waiting 2 seconds..."
    sleep 2
done

# switch traffic if healthy, else rollback
if [ "$HEALTHY" = true ]; then
    echo ">> Switching Nginx upstream to $TARGET_CONTAINER..."
    
    # update nginx.conf upstream to point to new container
    if [ "$TARGET_COLOR" == "green" ]; then
        sed -i.bak 's/server app-blue:3000;/server app-green:3000;/g' "$CURRENT_CONF"
    else
        sed -i.bak 's/server app-green:3000;/server app-blue:3000;/g' "$CURRENT_CONF"
    fi
    rm -f "${CURRENT_CONF}.bak"

    # reload nginx without dropping active connections
    echo ">> Reloading Nginx configuration..."
    docker exec nginx-proxy nginx -s reload

    echo ">> Successfully switched traffic to $TARGET_COLOR!"

    # stop old container to free up memory
    echo ">> Stopping previous container ($OLD_CONTAINER)..."
    docker stop "$OLD_CONTAINER" || true

    echo "=========================================="
    echo "✔ Deployment Completed with ZERO Downtime!"
    echo "=========================================="
else
    echo "=========================================="
    echo "✖ Health check FAILED for $TARGET_CONTAINER!"
    # rollback: kill broken candidate, live traffic stays safe
    echo ">> Initiating ROLLBACK..."
    echo ">> Stopping candidate container $TARGET_CONTAINER..."
    docker stop "$TARGET_CONTAINER" || true
    echo ">> $OLD_CONTAINER remains LIVE. No user traffic was affected."
    echo "=========================================="
    exit 1
fi
