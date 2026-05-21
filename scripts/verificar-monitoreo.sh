#!/bin/bash

set -uo pipefail
ERRORS=0
ok()   { echo "  [OK]   $1"; }
fail() { echo "  [FAIL] $1"; ERRORS=$((ERRORS+1)); }

echo "=== Verificación del stack de monitoreo ==="
echo ""

echo "--- Servicios ---"
for svc in notes-backend prometheus grafana node-exporter cadvisor; do
    ST=$(docker inspect --format='{{.State.Status}}' "$svc" 2>/dev/null || echo "no encontrado")
    [ "$ST" = "running" ] && ok "$svc" || fail "$svc → $ST"
done

echo ""
echo "--- Endpoints ---"
# Prometheus y Grafana exponen puertos al host, los probamos vía localhost.
# Node-Exporter está aislado, usamos el contenedor backend como puente de red.

# Test Prometheus
CODE=$(curl -s -o /dev/null -w "%{http_code}" --max-time 5 "http://localhost:9090/-/healthy" 2>/dev/null || echo "000")
[ "$CODE" = "200" ] && ok "Prometheus → HTTP $CODE" || fail "Prometheus → HTTP $CODE"

# Test Grafana
CODE=$(curl -s -o /dev/null -w "%{http_code}" --max-time 5 "http://localhost:3000/api/health" 2>/dev/null || echo "000")
[ "$CODE" = "200" ] && ok "Grafana → HTTP $CODE" || fail "Grafana → HTTP $CODE"

# Test Node-Exporter (Ejecutado internamente a través del contenedor del backend)
CODE=$(docker exec notes-backend curl -s -o /dev/null -w "%{http_code}" --max-time 5 "http://node-exporter:9100/metrics" 2>/dev/null || echo "000")
[ "$CODE" = "200" ] && ok "Node-Exporter → HTTP $CODE" || fail "Node-Exporter → HTTP $CODE"

echo ""
echo "--- Targets en Prometheus ---"
python3 - << 'PYEOF'
import urllib.request, json
try:
    with urllib.request.urlopen("http://localhost:9090/api/v1/targets", timeout=5) as r:
        data = json.loads(r.read())
    for t in data["data"]["activeTargets"]:
        job  = t["labels"].get("job","?")
        health = t["health"]
        icon = "[OK]  " if health == "up" else "[FAIL]"
        print(f"  {icon} {job} → {health}")
except Exception as e:
    print(f"  [FAIL] No se pudo conocer Prometheus: {e}")
PYEOF

echo ""
[ "$ERRORS" -eq 0 ] && echo "Stack de monitoreo OK" || echo "$ERRORS servicios con problemas"
