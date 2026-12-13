# Stage 1: Build installable Android APK with Flutter + Android SDK
FROM ghcr.io/cirruslabs/flutter:stable AS builder
WORKDIR /app

ARG API_BASE_URL=http://10.0.2.2:8080/api/v1

COPY pubspec.yaml ./
RUN flutter pub get

COPY . .
RUN flutter build apk --release --dart-define=API_BASE_URL=${API_BASE_URL}

# Stage 2: Serve installable APK download page with MATYKA logo & favicon
FROM nginx:alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY apk-download.html /usr/share/nginx/html/index.html
COPY favicon.png /usr/share/nginx/html/favicon.png
COPY assets/images/matyka_logo.png /usr/share/nginx/html/matyka_logo.png
COPY --from=builder /app/build/app/outputs/flutter-apk/app-release.apk /usr/share/nginx/html/matyapp-release.apk
EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
