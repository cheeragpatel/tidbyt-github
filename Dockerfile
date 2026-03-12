FROM golang:1.22-bookworm AS builder

ARG PIXLET_VERSION=v0.34.0

RUN apt-get update && apt-get install -y --no-install-recommends \
    libwebp-dev \
    && rm -rf /var/lib/apt/lists/*

RUN go install tidbyt.dev/pixlet@${PIXLET_VERSION}

FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    libwebp-dev \
    && rm -rf /var/lib/apt/lists/*

COPY --from=builder /go/bin/pixlet /usr/local/bin/pixlet
COPY github_status.star /app/github_status.star
COPY entrypoint.sh /app/entrypoint.sh
RUN chmod +x /app/entrypoint.sh

WORKDIR /app

ENV TIDBYT_DEVICE_ID=""
ENV TIDBYT_API_TOKEN=""
ENV REFRESH_INTERVAL=60

ENTRYPOINT ["/app/entrypoint.sh"]
