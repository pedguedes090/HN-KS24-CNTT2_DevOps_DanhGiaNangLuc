#!/bin/sh
# Mục 4.1.3 – chạy PostgreSQL bằng image có sẵn. Viết lệnh bên dưới.
# Script phải chạy được nhiều lần liên tiếp mà không lỗi.
set -e

# Chạy lại lần hai không lỗi: dọn container cũ cùng tên (volume pgdata-tk vẫn giữ)
docker rm -f pg-tim-kiem >/dev/null 2>&1 || true

docker run -d \
  --name pg-tim-kiem \
  --restart unless-stopped \
  -p 5436:5432 \
  -e POSTGRES_DB=timkiem \
  -e POSTGRES_USER=tk \
  -e POSTGRES_PASSWORD=tk2026 \
  -v pgdata-tk:/var/lib/postgresql/data \
  --memory 256m \
  postgres:16-alpine
