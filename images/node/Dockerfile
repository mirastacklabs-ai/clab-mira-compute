# SPDX-License-Identifier: Apache-2.0
FROM debian:trixie-slim@sha256:faa19aad47c2bab02ff384beff2e98af8a452d6a089015a639b502e123d48979
ARG FLAMEGRAPH_REF=41fee1f99f9276008b7cd112fca19dc3ea84ac32
RUN apt-get update && apt-get install -y --no-install-recommends \
      procps psmisc sysstat strace linux-perf stress-ng gcc libc6-dev make \
      util-linux iproute2 tini gdb less vim-tiny file ca-certificates curl perl \
    && curl -fsSL "https://github.com/brendangregg/FlameGraph/archive/${FLAMEGRAPH_REF}.tar.gz" \
      | tar -xz -C /opt && mv /opt/FlameGraph-* /opt/FlameGraph \
    && apt-get purge -y curl && apt-get autoremove -y && rm -rf /var/lib/apt/lists/*
ENV PATH=/opt/FlameGraph:$PATH
LABEL org.opencontainers.image.source=https://github.com/mirastacklabs-ai/clab-mira-compute
ENTRYPOINT ["/usr/bin/tini", "--"]
CMD ["sleep", "infinity"]
