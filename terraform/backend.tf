# Удалённый backend: объектное хранилище MinIO с S3-совместимым API.
# Хранилище запускается вне кластера (state/compose.yaml), поэтому state
# переживает пересоздание кластера kind.
#   use_lockfile - блокировка объектом terraform.tfstate.tflock;
#   encrypt      - шифрование объекта на стороне сервера (SSE-S3).
# Ключи доступа в коде отсутствуют: они читаются из переменных окружения
# AWS_ACCESS_KEY_ID и AWS_SECRET_ACCESS_KEY.
terraform {
  backend "s3" {
    bucket = "tfstate"
    key    = "gitops31/terraform.tfstate"
    region = "us-east-1"

    endpoints = {
      s3 = "http://localhost:9310"
    }

    use_path_style = true
    use_lockfile   = true
    encrypt        = true

    # Параметры для S3-совместимого хранилища вне AWS.
    skip_credentials_validation = true
    skip_region_validation      = true
    skip_requesting_account_id  = true
    skip_metadata_api_check     = true
    skip_s3_checksum            = true
  }
}
