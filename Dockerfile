# syntax=docker/dockerfile:1
#
# xsshd — Alpine sshd for jump / proxy usage
#   * root login allowed, public-key only (no passwords, no empty passwords)
#   * built-in per-source IP penalties (OpenSSH PerSourcePenalties) instead of fail2ban
#   * logs to stderr -> `docker logs` (sshd -D -e)
#   * host keys are generated at container start, never baked into the image
#
FROM alpine:3.24

LABEL maintainer="Charles <charlesxiao>" \
      org.opencontainers.image.title="xsshd" \
      org.opencontainers.image.source="https://github.com/Charles-x/xsshd" \
      org.opencontainers.image.description="Key-only root sshd for jump/proxy use, with built-in per-source penalties and stderr logging" \
      org.opencontainers.image.version="v3.0"

RUN apk add --no-cache openssh tzdata \
 && cp /usr/share/zoneinfo/Asia/Shanghai /etc/localtime \
 && mkdir -p /run/sshd /root/.ssh \
 && chmod 700 /root/.ssh \
 && rm -f /etc/ssh/ssh_host_* /root/.ssh/id_* \
 && rm -rf /var/cache/apk/*

COPY sshd_config /etc/ssh/sshd_config
COPY authorized_keys /root/.ssh/authorized_keys
COPY entrypoint.sh /entrypoint.sh

RUN chmod 600 /root/.ssh/authorized_keys && chmod 755 /entrypoint.sh

EXPOSE 22 20000 20001 20002 20003 20004 20005 20006 20007 20010

# ssh-keyscan only performs a key exchange; 127.0.0.1 is exempt from penalties / limits
HEALTHCHECK --interval=60s --timeout=5s --start-period=10s --retries=3 \
  CMD ssh-keyscan -T 4 -t ed25519 127.0.0.1 2>/dev/null | grep -q ssh-ed25519 || exit 1

ENTRYPOINT ["/entrypoint.sh"]
# -D: foreground, -e: log to stderr (captured by docker json-file, rotate with --log-opt)
CMD ["-D", "-e"]
