import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
import os

# Set testing environment variable before importing app
os.environ["TESTING"] = "1"

from app.main import app
from app.database import get_db, Base

# Test database URL - use SQLite for testing
SQLALCHEMY_DATABASE_URL = "sqlite:///./test.db"

engine = create_engine(SQLALCHEMY_DATABASE_URL, connect_args={"check_same_thread": False})
TestingSessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)

def override_get_db():
    try:
        db = TestingSessionLocal()
        yield db
    finally:
        db.close()

app.dependency_overrides[get_db] = override_get_db

@pytest.fixture(scope="module")
def client():
    # Create tables
    Base.metadata.create_all(bind=engine)
    
    # Test the database connection
    try:
        from sqlalchemy import text
        db = TestingSessionLocal()
        db.execute(text("SELECT 1"))
        db.close()
    except Exception as e:
        pytest.skip(f"Database connection failed: {e}")
    
    with TestClient(app) as c:
        yield c
    # Drop tables
    Base.metadata.drop_all(bind=engine)

def test_read_root(client):
    response = client.get("/")
    assert response.status_code == 200
    assert response.json()["message"] == "FastAPI ECS Fargate Demo"
    assert response.json()["status"] == "healthy"

def test_health_check(client):
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json()["status"] == "healthy"
    assert response.json()["database"] == "connected"

def test_create_item(client):
    response = client.post(
        "/items/",
        json={"name": "Test Item", "description": "Test Description"}
    )
    assert response.status_code == 200
    data = response.json()
    assert data["name"] == "Test Item"
    assert data["description"] == "Test Description"
    assert "id" in data
    assert "created_at" in data

def test_read_items(client):
    # First create an item
    client.post(
        "/items/",
        json={"name": "Test Item 2", "description": "Test Description 2"}
    )
    
    response = client.get("/items/")
    assert response.status_code == 200
    data = response.json()
    assert isinstance(data, list)
    assert len(data) >= 1

def test_read_item(client):
    # Create an item first
    create_response = client.post(
        "/items/",
        json={"name": "Test Item 3", "description": "Test Description 3"}
    )
    item_id = create_response.json()["id"]
    
    response = client.get(f"/items/{item_id}")
    assert response.status_code == 200
    data = response.json()
    assert data["name"] == "Test Item 3"
    assert data["id"] == item_id

def test_read_nonexistent_item(client):
    response = client.get("/items/999999")
    assert response.status_code == 404
    assert response.json()["detail"] == "Item not found"