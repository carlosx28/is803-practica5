#!/usr/bin/env bash
# Cada prueba muestra el comando, su salida y el codigo de salida.
fallos=0
prueba() { # prueba <titulo> <ok|bloqueado> <comando>
  echo "### $1"
  echo "\$ $3"
  eval "$3" 2>&1
  rc=$?
  echo; echo "codigo de salida: $rc"
  if { [ "$2" = ok ] && [ $rc -ne 0 ]; } || { [ "$2" = bloqueado ] && [ $rc -eq 0 ]; }; then
    echo "NO CUMPLE"; fallos=1
  else
    echo "CUMPLE (esperado: $2)"
  fi
}
for i in $(seq 1 30); do curl -sf localhost:8080/api/health >/dev/null && break; sleep 2; done
IP_DB=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$(docker compose ps -q db)")

prueba "Servicios en ejecucion" ok "docker compose ps --format 'table {{.Service}}\t{{.State}}\t{{.Ports}}'"
prueba "Proxy llega al backend" ok "docker compose exec -T proxy curl -sS -i http://backend:8000/api/health"
prueba "Configuracion de NGINX" ok "docker compose exec -T proxy nginx -t"
prueba "Recarga de NGINX" ok "docker compose exec -T proxy nginx -s reload"
sleep 2
prueba "Cliente consulta la API por el proxy" ok "docker compose exec -T client curl -sS -i http://proxy:8080/api/health"
prueba "Cliente descarga un archivo por el proxy" ok "docker compose exec -T client curl -sS -i http://proxy:8080/files/aviso.txt"
prueba "Cliente no llega directo al backend" bloqueado "docker compose exec -T client curl -sS --max-time 5 http://backend:8000/api/health"
prueba "Cliente no llega a PostgreSQL por nombre" bloqueado "docker compose exec -T client nc -z -v -w 5 db 5432"
prueba "Cliente no llega a PostgreSQL por IP" bloqueado "docker compose exec -T client nc -z -v -w 5 $IP_DB 5432"
prueba "El anfitrion no tiene publicado el 5432" bloqueado "nc -z -v -w 5 localhost 5432"
prueba "Control: el backend si consulta PostgreSQL" ok "docker compose exec -T backend php -r '\$p = new PDO(\"pgsql:host=db;dbname=laboratorio\", getenv(\"DB_USERNAME\"), getenv(\"DB_PASSWORD\")); echo \$p->query(\"select 1\")->fetchColumn();'"
exit $fallos
