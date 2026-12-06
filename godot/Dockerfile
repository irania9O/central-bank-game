# Serves the Web export produced by CI (godot/build/web).
# Build locally after exporting:  docker build -t game-web .
# Behind Iran sanctions: --build-arg REGISTRY=docker.arvancloud.ir/library/
ARG REGISTRY=
FROM ${REGISTRY}nginx:1.27-alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY build/web /usr/share/nginx/html
EXPOSE 80
