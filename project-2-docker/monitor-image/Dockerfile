FROM ubuntu:22.04

LABEL maintainer="Varun Nair <coderv1304@gmail.com>"
LABEL version="2.0.0"
LABEL description="Cipher-Watch Monitor - Real-time monitoring with anomaly detection"

ENV MONITOR_USER=monitor \
    MONITOR_HOME=/home/monitor \
    MONITOR_LOG_DIR=/var/log/monitor \
    APP_HOME=/opt/monitor \
    PATH="/opt/monitor/scripts:${PATH}" \
    DEBIAN_FRONTEND=noninteractive \
    TZ=UTC

RUN apt-get update && apt-get install -y --no-install-recommends \
    bash coreutils findutils grep sed gawk bc curl ca-certificates \
    procps sysstat syslog-ng-core sudo tzdata dnsutils iputils-ping && \
    rm -rf /var/lib/apt/lists/* && \
    rm -f /usr/bin/apt* /usr/bin/dpkg*

RUN groupadd -r -g 1001 ${MONITOR_USER} && \
    useradd -r -u 1001 -g ${MONITOR_USER} -d ${MONITOR_HOME} \
    -s /sbin/nologin -c "Cipher-Watch Monitor" ${MONITOR_USER}

RUN mkdir -p ${MONITOR_HOME} ${MONITOR_LOG_DIR} ${APP_HOME}/{scripts,config,health} && \
    chown -R ${MONITOR_USER}:${MONITOR_USER} ${MONITOR_HOME} ${MONITOR_LOG_DIR} ${APP_HOME}

COPY --chown=${MONITOR_USER}:${MONITOR_USER} \
    scripts/monitor.sh \
    scripts/check-dependencies.sh \
    ${APP_HOME}/scripts/

COPY --chown=${MONITOR_USER}:${MONITOR_USER} \
    config/monitor.conf.docker ${APP_HOME}/config/monitor.conf

COPY --chown=${MONITOR_USER}:${MONITOR_USER} \
    entrypoint.sh ${APP_HOME}/entrypoint.sh

COPY --chown=${MONITOR_USER}:${MONITOR_USER} \
    health/health-check.sh ${APP_HOME}/health/health-check.sh

RUN chmod +x ${APP_HOME}/scripts/*.sh ${APP_HOME}/entrypoint.sh ${APP_HOME}/health/health-check.sh

VOLUME ["${MONITOR_LOG_DIR}"]
WORKDIR ${MONITOR_HOME}
USER ${MONITOR_USER}

HEALTHCHECK --interval=30s --timeout=10s --start-period=10s --retries=3 \
    CMD ${APP_HOME}/health/health-check.sh || exit 1

ENTRYPOINT ["${APP_HOME}/entrypoint.sh"]
CMD ["monitor"]
