from app.db.seed import seed_countries
from app.db.session import engine, SessionLocal
from app.db.base import Base
import app.models


def init_db():
    Base.metadata.create_all(bind=engine)
    db = SessionLocal()
    try:
        seed_countries(db)
    finally:
        db.close()
