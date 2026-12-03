# The build stage runs on the build host and cross-compiles for the
# target, so a multi-platform build does not run the compiler under QEMU.
FROM --platform=$BUILDPLATFORM debian:trixie-slim AS build
ARG TARGETARCH
RUN dpkg --add-architecture $TARGETARCH \
  && apt-get update \
  && apt-get install -y --no-install-recommends \
    autoconf \
    automake \
    build-essential \
    ca-certificates \
    cmake \
    crossbuild-essential-$TARGETARCH \
    curl \
    git \
    jq \
    libtool \
    libtool-bin \
    make \
    libboost-filesystem1.88-dev:$TARGETARCH \
    libboost-log1.88-dev:$TARGETARCH \
    libboost-thread1.88-dev:$TARGETARCH \
    libcurl4-openssl-dev:$TARGETARCH \
    libgoogle-perftools-dev:$TARGETARCH \
    libhiredis-dev:$TARGETARCH \
    libjansson-dev:$TARGETARCH \
    libssl-dev:$TARGETARCH \
    zlib1g-dev:$TARGETARCH

WORKDIR /usr/local/src/drachtio-server
COPY . .
RUN ./bootstrap.sh
WORKDIR /usr/local/src/drachtio-server/build
ARG MYVERSION=1.0.0
RUN ../configure --host=$(dpkg-architecture -a $TARGETARCH -qDEB_HOST_GNU_TYPE) \
  --enable-tcmalloc=yes CPPFLAGS='-DNDEBUG' CXXFLAGS='-O2'
RUN make -j$(nproc) MYVERSION=${MYVERSION}

FROM debian:trixie-slim
RUN apt-get update \
  && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    jq \
    less \
    libboost-filesystem1.88.0 \
    libboost-log1.88.0 \
    libboost-thread1.88.0 \
    libgoogle-perftools4t64 \
    libhiredis1.1.0 \
    libjansson4 \
    net-tools \
    procps \
    sudo \
  && rm -rf /var/lib/apt/lists/* /var/cache/apt/archives/*

COPY --from=build /usr/local/src/drachtio-server/build/drachtio /usr/local/bin/
COPY docker.drachtio.conf.xml /etc/drachtio.conf.xml
COPY ./entrypoint.sh /

VOLUME ["/config"]

ENTRYPOINT ["/entrypoint.sh"]

RUN echo '%sudo   ALL=(ALL:ALL) NOPASSWD: ALL' > /etc/sudoers.d/nopasswd && \
  groupadd --gid 1000 drachtio && \
  useradd --uid 1000 --gid drachtio -G sudo --shell /bin/bash --create-home drachtio
USER drachtio
WORKDIR /home/drachtio

CMD ["drachtio"]
