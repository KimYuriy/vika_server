FROM dart:stable AS build

WORKDIR /app
COPY . .
RUN dart pub get
RUN dart pub global activate dart_frog_cli
ENV PATH="/root/.pub-cache/bin:${PATH}"
RUN dart_frog build
RUN mkdir -p /out && dart compile exe build/bin/server.dart -o /out/vika_server

FROM debian:bookworm-slim
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/*
COPY --from=build /out/vika_server /usr/local/bin/vika_server

WORKDIR /var/lib/vika
ENV PORT=8080
EXPOSE 8080
CMD ["vika_server"]