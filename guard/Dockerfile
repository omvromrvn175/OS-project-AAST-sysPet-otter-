FROM alpine:3.22

RUN apk add --no-cache bash coreutils gawk iproute2 \
    && addgroup -S -g 10001 syspet \
    && adduser -S -D -H -u 10001 -G syspet syspet \
    && mkdir -p /app /data \
    && chown -R 10001:10001 /app /data

WORKDIR /app
COPY --chown=10001:10001 scripts/ /app/scripts/
USER 10001:10001
ENTRYPOINT ["bash", "/app/scripts/guard_loop.sh"]
