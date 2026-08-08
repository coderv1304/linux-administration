# Multi-stage Docker build
FROM ubuntu:22.04 AS builder
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential curl ca-certificates && \
    rm -rf /var/lib/apt/lists/*

FROM ubuntu:22.04

LABEL maintainer="Varun Nair <coderv1304@gmail.com>"
LABEL version="2.0.0"
LABEL description="Cipher-Watch Backup - Production backup with AES-256 encryption"

ENV BACKUP_USER=backupapp \
    BACKUP_HOME=/home/backupapp \
    BACKUP_DATA_DIR=/home/backupapp/data \
    BACKUP_DEST=/backups \
    RESTORE_TEST_DIR=/tmp/restore-test \
    APP_HOME=/opt/backup \
    PATH="/opt/backup/scripts:${PATH}" \
    DEBIAN_FRONTEND=noninteractive \
    TZ=UTC

# Install dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    bash coreutils findutils grep sed gawk tar gzip bzip2 xz-utils \
    openssl curl ca-certificates jq procps util-linux syslog-ng-core \
    sudo tzdata dnsutils iputils-ping && \
    rm -rf /var/lib/apt/lists/* && \
    rm -f /usr/bin/apt* /usr/bin/dpkg* /usr/sbin/service

# Create non-root user
RUN groupadd -r -g 1000 ${BACKUP_USER} && \
    useradd -r -u 1000 -g ${BACKUP_USER} -d ${BACKUP_HOME} \
    -s /sbin/nologin -c "Cipher-Watch Backup" ${BACKUP_USER}

# Create directories
RUN mkdir -p ${BACKUP_HOME} ${BACKUP_DATA_DIR} ${BACKUP_DEST} ${RESTORE_TEST_DIR} \
    ${APP_HOME}/scripts ${APP_HOME}/config ${APP_HOME}/health /var/log/backup && \
    chown -R ${BACKUP_USER}:${BACKUP_USER} ${BACKUP_HOME} ${BACKUP_DEST} \
    ${RESTORE_TEST_DIR} ${APP_HOME} /var/log/backup

# Copy scripts from Project 1
COPY --chown=${BACKUP_USER}:${BACKUP_USER} \
    scripts/backup.sh \
    scripts/check-dependencies.sh \
    scripts/logs-rotation.sh \
    ${APP_HOME}/scripts/

# Copy config
COPY --chown=${BACKUP_USER}:${BACKUP_USER} \
    config/backup.conf.docker \
    ${APP_HOME}/config/backup.conf

# Copy container scripts
COPY --chown=${BACKUP_USER}:${BACKUP_USER} \
    entrypoint.sh ${APP_HOME}/entrypoint.sh

COPY --chown=${BACKUP_USER}:${BACKUP_USER} \
    health/health-check.sh ${APP_HOME}/health/health-check.sh

# Make executable
RUN chmod +x ${APP_HOME}/scripts/*.sh ${APP_HOME}/entrypoint.sh ${APP_HOME}/health/health-check.sh

VOLUME ["${BACKUP_DATA_DIR}", "${BACKUP_DEST}"]
WORKDIR ${BACKUP_HOME}
USER ${BACKUP_USER}

HEALTHCHECK --interval=30s --timeout=10s --start-period=10s --retries=3 \
    CMD ${APP_HOME}/health/health-check.sh || exit 1

ENTRYPOINT ["${APP_HOME}/entrypoint.sh"]
CMD ["backup"]

LABEL org.opencontainers.image.source="https://github.com/coderv1304/Cipher-Watch"
LABEL org.opencontainers.image.version="2.0.0"
