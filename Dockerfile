FROM alpine:3.23 AS build
RUN apk add --no-cache curl unzip ca-certificates && \
    curl -fsSL --retry 3 https://github.com/XTLS/Xray-core/releases/download/v26.12.31/Xray-linux-64.zip -o x.zip && \
    echo '0bbcb82064445b3bac014f36769a5edb0450572648663980b37348c4ecd2b6dd  x.zip' | sha256sum -c - && \
    unzip x.zip xray && chmod 755 xray
FROM alpine:3.23
COPY --from=build /xray /usr/local/bin/xray
COPY start.sh /start.sh
USER 10001:10001
EXPOSE 10000
CMD ["sh","/start.sh"]
