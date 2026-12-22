FROM jenkins/inbound-agent:latest
USER root
RUN apt-get update && apt-get install -y build-essential debhelper devscripts shellcheck python3 \
    && rm -rf /var/lib/apt/lists/*
USER jenkins
