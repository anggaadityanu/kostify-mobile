from urllib.parse import quote_plus

from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    db_host: str = "db"
    db_port: int = 3306
    db_user: str = "root"
    db_password: str = "p455w0rd"
    db_name: str = "kostify"
    app_env: str = "local"

    jwt_secret: str = "dev-secret-ganti-nanti"
    jwt_algorithm: str = "HS256"
    jwt_expire_minutes: int = 60
    refresh_expire_days: int = 30
    # Alamat dasar file storage Laravel, mis. https://kostify.test/storage
    # Dikosongkan dulu: foto dikembalikan sebagai path relatif.
    storage_base_url: str = ""
    # Lokasi folder storage/app/public milik Laravel di dalam container API
    laravel_public_dir: str = "/laravel-public"
    midtrans_server_key: str = ""
    midtrans_snap_url: str = "https://app.sandbox.midtrans.com/snap/v1/transactions"
    firebase_credentials: str = "/app/firebase-service-account.json"
    google_android_client_id: str = "978597308061-6b5u10ggov5dnfl5kpncug12hvd3gqhk.apps.googleusercontent.com"

    @property
    def database_url(self) -> str:
        return (
            f"mysql+pymysql://{self.db_user}:{quote_plus(self.db_password)}"
            f"@{self.db_host}:{self.db_port}/{self.db_name}?charset=utf8mb4"
        )


settings = Settings()