#!/bin/bash
echo "Esperando a Postgres con las credenciales del entorno..."

until python3 -c "
import psycopg2, os, sys
try:
    psycopg2.connect(
        host=os.getenv('DB_HOST', 'db'),
        port=os.getenv('DB_PORT', '5432'),
        dbname=os.getenv('DB_NAME', 'notesdb'),
        user=os.getenv('DB_USER', 'postgres'),
        password=os.getenv('DB_PASSWORD')
    )
    sys.exit(0)
except Exception as e:
    sys.exit(1)
" 2>/dev/null; do
    echo "  Postgres no disponible o credenciales incorrectas, reintentando en 2s..."
    sleep 2
done

echo "Postgres listo. Iniciando app..."
python3 -c "import app; app.init_db()" 2>/dev/null || true
exec "$@"
