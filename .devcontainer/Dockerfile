FROM mcr.microsoft.com/devcontainers/python:1-3.11-bookworm

# Install MySQL 8.0 compatible CLI client so members can run SQL scripts directly in Codespaces
RUN apt-get update \
    && export DEBIAN_FRONTEND=noninteractive \
    && apt-get install -y --no-install-recommends default-mysql-client make \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*
