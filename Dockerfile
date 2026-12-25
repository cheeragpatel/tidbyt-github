FROM golang:1.22-bookworm@sha256:3d699e4d15d0f8f13c9195c0632a16702b8cbdece2955af1c23b37ae5d55a253 AS builder

ARG PIXLET_VERSION=v0.34.0

RUN apt-get update && apt-get install -y --no-install-recommends \
    libwebp-dev \
    && rm -rf /var/lib/apt/lists/*

RUN go install tidbyt.dev/pixlet@${PIXLET_VERSION}

FROM debian:bookworm-slim@sha256:8fc23199a66929a35c183c2592c022cd5a99f07fd512fc0e1b9cee4b7329fe2c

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
