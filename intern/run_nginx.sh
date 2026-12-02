#!/bin/sh
# Mục 4.1.2 – chạy trang tĩnh bằng image nginx có sẵn. Viết lệnh bên dưới.
# Script phải chạy được nhiều lần liên tiếp mà không lỗi.
set -e

# Thư mục chứa script (để gắn đúng intern/site dù chạy từ đâu)
SITE_DIR="$(cd "$(dirname "$0")" && pwd)/site"

# Chạy lại lần hai không lỗi: dọn container cũ cùng tên trước khi tạo mới
docker rm -f web-static >/dev/null 2>&1 || true

docker run -d \
  --name web-static \
  --restart on-failure:3 \
  -p 8084:80 \
  -v "$SITE_DIR:/usr/share/nginx/html:ro" \
  nginx:1.27-alpine
