import os
from urllib.parse import quote_plus

from dotenv import load_dotenv
from sqlmodel import SQLModel, Session, create_engine

import models

load_dotenv()

DB_USER = os.getenv("DB_USER", "root")
DB_PASSWORD = quote_plus(os.getenv("DB_PASSWORD", ""))
DB_HOST = os.getenv("DB_HOST", "localhost")
DB_PORT = os.getenv("DB_PORT", "3306")
DB_NAME = os.getenv("DB_NAME", "pad_training")

URL_BASE = f"mysql+pymysql://{DB_USER}:{DB_PASSWORD}@{DB_HOST}:{DB_PORT}/{DB_NAME}"

engine = create_engine(URL_BASE, echo=False)


def creer_tables():
    SQLModel.metadata.create_all(engine)


def obtenir_db():
    with Session(engine) as db:
        yield db


if __name__ == "__main__":
    creer_tables()
    print("Tables créées dans MySQL !")