import json
from unittest.mock import MagicMock, patch
import pytest

# Forzamos la importación limpia ya que estamos parados en /backend
import app as flask_app


@pytest.fixture
def client():
    # Simulamos el patch directamente sobre el módulo importado de forma explícita
    with patch('app.get_conn') as mock_conn:
        mock_cursor = MagicMock()
        mock_conn.return_value.cursor.return_value = mock_cursor
        
        # Simulación para el método GET (fetchall)
        mock_cursor.fetchall.return_value = [
            (1, "Nota test", "Contenido test", "2026-05-13 00:00:00")
        ]
        
        # Simulación para el método POST (fetchone)
        mock_cursor.fetchone.return_value = (1,)
        
        flask_app.app.config['TESTING'] = True
        with flask_app.app.test_client() as client:
            yield client


def test_health(client):
    with patch('app.get_conn') as mock_conn:
        mock_conn.return_value  # Simula conexión exitosa a la BD
        r = client.get('/health')
        assert r.status_code == 200
        data = json.loads(r.data)
        assert 'status' in data


def test_get_notes(client):
    r = client.get('/api/notes')
    assert r.status_code == 200
    data = json.loads(r.data)
    assert isinstance(data, list)


def test_create_note(client):
    r = client.post(
        '/api/notes',
        data=json.dumps({'title': 'Test', 'content': 'Contenido'}),
        content_type='application/json'
    )
    assert r.status_code == 201


def test_create_note_sin_titulo(client):
    r = client.post(
        '/api/notes',
        data=json.dumps({'content': 'Sin título'}),
        content_type='application/json'
    )
    # Debe fallar internamente si falta el campo obligatorio 'title'
    assert r.status_code in [400, 500]


def test_delete_note(client):
    r = client.delete('/api/notes/1')
    assert r.status_code == 200
