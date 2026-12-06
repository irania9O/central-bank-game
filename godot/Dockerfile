# ---- Stage 1: export the Godot project to Web ----
FROM docker.arvancloud.ir/library/debian:bookworm-slim AS build
ARG GODOT_VERSION=4.7.2
RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates wget unzip libfontconfig1 && rm -rf /var/lib/apt/lists/*
WORKDIR /opt
RUN wget -q https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/Godot_v${GODOT_VERSION}-stable_linux.x86_64.zip \
 && unzip -q Godot_v${GODOT_VERSION}-stable_linux.x86_64.zip \
 && mv Godot_v${GODOT_VERSION}-stable_linux.x86_64 /usr/local/bin/godot \
 && rm *.zip
RUN wget -q https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/Godot_v${GODOT_VERSION}-stable_export_templates.tpz \
 && mkdir -p ~/.local/share/godot/export_templates/${GODOT_VERSION}.stable \
 && unzip -q Godot_v${GODOT_VERSION}-stable_export_templates.tpz \
 && mv templates/web_* ~/.local/share/godot/export_templates/${GODOT_VERSION}.stable/ \
 && rm -rf templates *.tpz
WORKDIR /src
COPY . .
RUN mkdir -p build/web \
 && godot --headless --import || true
RUN godot --headless --export-release "Web" build/web/index.html \
 && test -f build/web/index.wasm

# ---- Stage 2: serve with nginx ----
FROM docker.arvancloud.ir/library/nginx:1.27-alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /src/build/web /usr/share/nginx/html
EXPOSE 80
