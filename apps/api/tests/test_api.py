from fastapi.testclient import TestClient
from app.main import app

client = TestClient(app)

def test_health():
    response = client.get('/health')
    assert response.status_code == 200
    assert response.json()['status'] == 'ok'

def test_api_root():
    response = client.get('/v1')
    assert response.status_code == 200
    assert response.json()['workflow'] == 'plan-search-synthesize'

def test_research_validates_question_length():
    response = client.post('/v1/research/run', json={'question': 'short'})
    assert response.status_code == 422
