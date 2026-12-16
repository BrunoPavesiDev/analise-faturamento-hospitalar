
import os
from pathlib import Path

from dotenv import load_dotenv
from sqlalchemy import create_engine, URL

# Localiza a raiz do projeto
ROOT_DIR = Path(__file__).resolve().parent.parent

# Carrega as configurações
load_dotenv(ROOT_DIR / ".env")


def get_engine():

    url = URL.create(
        drivername="postgresql+psycopg2",
        username=os.getenv("DB_USER"),
        password=os.getenv("DB_PASSWORD"),
        host=os.getenv("DB_HOST"),
        port=int(os.getenv("DB_PORT", "5432")),
        database=os.getenv("DB_NAME")
    )

    engine = create_engine(
        url,
        pool_pre_ping=True
    )

    return engine
