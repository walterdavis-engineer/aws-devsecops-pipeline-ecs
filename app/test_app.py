from app import app


def _client():
    return app.test_client()


def test_health_ok():
    resp = _client().get("/health")
    assert resp.status_code == 200
    assert resp.get_json()["status"] == "healthy"


def test_index_ok():
    resp = _client().get("/")
    assert resp.status_code == 200
    body = resp.get_json()
    assert body["status"] == "ok"
    assert body["service"] == "copious-devsecops-demo"
