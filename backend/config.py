import os
from dotenv import load_dotenv

load_dotenv()


class Config:

    SECRET_KEY = os.getenv(
        "SECRET_KEY",
        "development-secret-key"
    )

    DEBUG = os.getenv(
        "FLASK_DEBUG", "False"
    ).lower() in ("true", "1", "yes")

    VIRUSTOTAL_API_KEY = os.getenv(
        "VIRUSTOTAL_API_KEY", ""
    )
