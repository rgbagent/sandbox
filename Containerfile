FROM ghcr.io/anomalyco/opencode:2.6.7

COPY scripts/install-tools.sh /tmp/install-tools.sh
RUN /bin/sh /tmp/install-tools.sh && rm /tmp/install-tools.sh

WORKDIR /workspace

EXPOSE 4096

CMD ["serve", "--hostname", "0.0.0.0", "--port", "4096"]
