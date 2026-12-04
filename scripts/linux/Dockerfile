FROM ubuntu:22.04
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
       build-essential cmake ninja-build ccache libboost-dev libssl-dev binutils python3 \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /work
ENTRYPOINT ["bash", "/source/scripts/linux/build.sh"]
