# ---------- Giai đoạn build: image có Gradle + JDK 17 ----------
FROM gradle:8.10.2-jdk17 AS build
WORKDIR /src

# Copy phần khai báo build trước để tận dụng cache của Docker
COPY --chown=gradle:gradle settings.gradle build.gradle ./
COPY --chown=gradle:gradle gradle ./gradle
COPY --chown=gradle:gradle src ./src

# Tạo tệp jar chạy được: build/libs/shoplite.jar
RUN gradle bootJar --no-daemon

# ---------- Giai đoạn chạy: chỉ JRE 17 + tệp jar (không JDK, Gradle, mã nguồn) ----------
FROM eclipse-temurin:17-jre-alpine

# User thường để ứng dụng không chạy bằng root
RUN addgroup -S app && adduser -S app -G app

WORKDIR /app
COPY --from=build --chown=app:app /src/build/libs/shoplite.jar /app/shoplite.jar

# Phiên bản trả ở /api/version: --build-arg APP_VERSION=phat-hanh-1 khi phát hành
ARG APP_VERSION=dev
ENV APP_VERSION=${APP_VERSION}

USER app
EXPOSE 8080

# Healthcheck gọi /actuator/health (busybox trong image alpine có wget, không có curl)
HEALTHCHECK --interval=10s --timeout=3s --start-period=40s --retries=6 \
  CMD wget -qO- http://127.0.0.1:8080/actuator/health | grep -q '"status":"UP"' || exit 1

ENTRYPOINT ["java", "-jar", "/app/shoplite.jar"]
