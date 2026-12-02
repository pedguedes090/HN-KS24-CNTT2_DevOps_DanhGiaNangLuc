# Bài làm DevOps – ShopLite

Họ tên:
Mã sinh viên:
Lớp:
Repository: https://github.com/pedguedes090/HN-KS24-CNTT2_DevOps_DanhGiaNangLuc

## Pha 1 (không dùng AI) – tự đánh dấu phần đã push trước mốc 1

- [x] 4.1.1 Git  - [x] 4.1.2 Nginx  - [x] 4.1.3 PostgreSQL
- [x] 4.2.1 Dockerfile  - [x] 4.2.2 docker-compose  - [x] 4.2.3 CI

## Pha 2 (được dùng AI) – phần làm tiếp, có ghi nhật ký

### Báo cáo sự cố hệ thống junior/

| # | Hiện tượng (lỗi gì, xem ở đâu) | Nguyên nhân | Cách sửa | Kiểm chứng bằng lệnh nào |
|---|---|---|---|---|
| 1 | `docker compose -f junior/docker-compose.yml up -d` báo `service "web" depends on undefined service api` | Dịch vụ thật tên `shop` nhưng `web.depends_on` ghi `api` (sai tên, đề không cho đổi tên dịch vụ) | `web.depends_on: - shop` | `docker compose -f junior/docker-compose.yml up -d --build` |
| 2 | Qua proxy: `curl -i http://localhost:8085/api/products` trả `502 Bad Gateway`, log `connect() failed (111: Connection refused) while connecting to upstream` | `nginx/default.conf` `proxy_pass http://shop:8080` trong khi shop nghe cổng 9090 (`SERVER_PORT=9090`) | `proxy_pass http://shop:9090` | `docker compose -f junior/docker-compose.yml logs web` và `curl -s http://localhost:8085/api/products` |
| 3 | Nginx không nạp cấu hình của mình (vẫn trả trang mặc định / 404) | Mount sai kiểu: `./nginx:/etc/nginx/conf.d/default.conf:ro` (gắn cả thư mục vào đường dẫn tệp) | `./nginx/default.conf:/etc/nginx/conf.d/default.conf:ro` | `docker compose -f junior/docker-compose.yml exec web cat /etc/nginx/conf.d/default.conf` |
| 4 | `curl http://localhost:8085/actuator/health` có `db: {"status":"DOWN"}`, log shop `FATAL: database "shoplite" does not exist` | `db` tạo CSDL `shop` (`POSTGRES_DB: shop`) nhưng `shop` lại kết nối `DB_NAME: shoplite` | `db.POSTGRES_DB: shoplite` cho khớp `shop.DB_NAME` | `curl -s http://localhost:8085/actuator/health` (db UP) |
| 5 | Shop khởi động lần đầu trên volume trống bị lỗi rồi phải restart mới lên; `docker compose ps` không có cột healthy | `depends_on` dạng ngắn chỉ chờ container *được tạo*, không chờ PostgreSQL sẵn sàng; không có healthcheck | Thêm healthcheck cho `db` (`pg_isready`) và cho `shop` (`/actuator/health`); `shop.depends_on.db.condition: service_healthy` | `docker compose -f junior/docker-compose.yml ps` → cả `db` và `shop` đều `healthy`; xem `RestartCount` = 0 |
| 6 | Nâng cao: db/shop từng lộ cổng và không có chính sách khởi động lại | Thiếu `restart`, thiếu network nội bộ, thiếu giới hạn bộ nhớ | Chỉ `web` mở cổng 8085; `restart: unless-stopped` cho cả 3; network nội bộ `noi-bo`; `shop.mem_limit: 384m` | `docker inspect --format '{{.HostConfig.PortBindings}} {{.HostConfig.RestartPolicy.Name}}'` từng container |

### Pipeline phát hành (release.yml): lỗi đã sửa

| # | Lỗi trong `.github/workflows/release.yml` | Nguyên nhân / cách sửa |
|---|---|---|
| 1 | Chỉ chạy khi `release: published` (không chạy khi push tag `phat-hanh-*`) | Đổi trigger thành `push: tags: ['phat-hanh-*']` |
| 2 | `actions/setup-java@v4` thiếu `distribution` → job lỗi | Thêm `distribution: temurin`, `java-version: '17'`, `cache: gradle` |
| 3 | Chạy test bằng `gradlew test` trong thư mục `app` nhưng thiếu quyền/không có bước build | Dùng `./gradlew test --no-daemon` trong `defaults.run.working-directory: app` |
| 4 | `push: false` → không đẩy image lên GHCR | `push: true` |
| 5 | Thiếu quyền ghi gói | Thêm `permissions: packages: write` (+ `contents: read`) |
| 6 | Tên image dùng `${{ github.repository_owner }}` nguyên bản (có chữ hoa) → GHCR từ chối | Chuẩn hoá chữ thường bằng `${GITHUB_REPOSITORY_OWNER,,}` |
| 7 | Nâng cao: đẩy image dù test đỏ, không có tag `latest`, image không mang phiên bản của tag | Tách job `test` và job `image` với `needs: test`; gắn thêm tag `latest`; truyền `build-args: APP_VERSION=${{ github.ref_name }}` để `/api/version` trả đúng tên tag |

### Nhật ký dùng AI

| # | Bạn hỏi AI điều gì | AI gợi ý gì | Bạn giữ / sửa / bỏ, vì sao |
|---|---|---|---|
| 1 | Đọc log `docker compose up` của `junior/`, tìm vì sao web không lên | AI chỉ ra `depends_on: api` không tồn tại và `proxy_pass` sai cổng 8080 so với `SERVER_PORT=9090` | Giữ: đúng, đối chiếu lại tệp compose và conf của đề |
| 2 | Gợi ý Dockerfile nhiều giai đoạn cho Spring Boot, image cuối ≤ 300 MB, chạy non-root | AI đề xuất nhiều giai đoạn `gradle:8.10.2-jdk17` → JRE 17, `adduser -S`, `HEALTHCHECK` bằng `wget` | Giữ cách chia giai đoạn; sửa base image cuối: bản AI gợi ý đầu tiên (`eclipse-temurin:17-jre-alpine`) vẫn quá lớn khi đo `docker images`, nên đổi sang `alpine` + `openjdk17-jre-headless` (JRE 17 nhỏ hơn, vẫn có `wget` của busybox) |
| 3 | Làm sao để shop chờ db sẵn sàng thật? | AI gợi ý `depends_on` + healthcheck | Giữ, nhưng bỏ gợi ý dùng `restart: always` cho db: dùng `unless-stopped` đúng yêu cầu đề |
| 4 | Pipeline GHCR báo `denied: permission_denied` | AI gợi ý thêm `permissions: packages: write` và hạ chữ thường tên chủ sở hữu | Giữ cả hai; bổ sung `needs: test` và tag `latest` theo yêu cầu nâng cao |
| 5 | Cách khai báo `.gitignore` để bỏ `.env*` nhưng vẫn commit `.env.example` | AI gợi ý `.env*` + `!.env.example` | Giữ; kiểm chứng lại bằng `git check-ignore -v` cho `.env`, `.env.local`, `junior/.env` và `.env.example` |
