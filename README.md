# IS-803 · Práctica 5: cinco nodos con proxy inverso

Cliente → NGINX (8080) → Laravel (8000) → PostgreSQL (5432), y NGINX → File Server.

    export APP_KEY="base64:$(openssl rand -base64 32)"
    export DB_PASSWORD="$(openssl rand -hex 16)"
    docker compose up -d --build
    ./scripts/comprobar.sh
    docker compose down -v

El flujo de GitHub Actions ejecuta estos mismos pasos.
