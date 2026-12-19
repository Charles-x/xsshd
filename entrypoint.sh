#!/bin/sh
# xsshd entrypoint: generate per-container host keys, optionally append runtime keys, exec sshd.
set -e

if [ ! -f /etc/ssh/ssh_host_ed25519_key ]; then
    ssh-keygen -A >/dev/null
fi

mkdir -p /run/sshd /root/.ssh
chmod 700 /root/.ssh

# Optional: inject additional authorized keys at runtime without rebuilding the image.
#   docker run ... -e XSSHD_AUTHORIZED_KEYS="ssh-ed25519 AAAA... name"
if [ -n "$XSSHD_AUTHORIZED_KEYS" ]; then
    touch /root/.ssh/authorized_keys
    printf '%s\n' "$XSSHD_AUTHORIZED_KEYS" >> /root/.ssh/authorized_keys
    chmod 600 /root/.ssh/authorized_keys
fi

exec /usr/sbin/sshd "$@"
