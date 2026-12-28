FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl unzip nginx-light libfontconfig1 libx11-6 libxcursor1 libxinerama1 libxi6 libxrandr2 libasound2 libgl1 && rm -rf /var/lib/apt/lists/*
COPY scripts/engine.sh /tmp/
RUN sh /tmp/engine.sh
WORKDIR /app
COPY game/project.godot game/drive.gd game/road.gd game/
COPY server/ server/
ENV PORT=8080
USER www-data
ENV HOME=/tmp
CMD ["sh","server/start.sh"]
