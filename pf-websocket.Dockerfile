# PHP release the WebSocket server runs. Keep it in step with pathfinder.Dockerfile.
# composer:2 alone would follow the newest PHP on every rebuild.
ARG PHP_VERSION=8.5.12

FROM composer:2 AS build
COPY websocket /app
WORKDIR /app

# Install exactly the versions in composer.lock.
RUN composer install --no-dev --optimize-autoloader

# The server drops messages over 384 KB, so large maps stop updating in open browsers. Allow 4 MB.
RUN grep -q 'JSON_DECODE_MAX_LENGTH    = 65536 \* 6;' app/Socket/TcpSocket.php \
    && sed -i 's/\(JSON_DECODE_MAX_LENGTH    = 65536 \* \)6;/\164;/' app/Socket/TcpSocket.php

FROM php:${PHP_VERSION}-cli-alpine AS final
COPY --from=build /app /app
COPY static/websocket/entrypoint.sh /entrypoint.sh
# Upgrade the base image's packages for security fixes; pathfinder.Dockerfile does too.
# --no-cache fetches fresh indexes, so no separate apk update is needed.
# su-exec lets the entrypoint drop from root to nobody after fixing log ownership.
RUN apk upgrade --no-cache \
    && apk add --no-cache su-exec \
    && chmod 0755 /entrypoint.sh
WORKDIR /app

# The server runs as nobody, not root. See static/websocket/entrypoint.sh.
ENTRYPOINT ["/entrypoint.sh"]
