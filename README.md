# xsshd

minimal Alpine sshd for jump / proxy use.

- root login allowed, **public key only** (`PermitRootLogin prohibit-password`, `PasswordAuthentication no`, `AuthenticationMethods publickey`)
- built-in per-source IP banning via OpenSSH `PerSourcePenalties` (`sshd_config`) — no fail2ban / iptables needed inside the container
- sshd logs to stderr (`-D -e`) so `docker logs` / `docker inspect` show auth events
- host keys generated at first start (not baked into the image, unique per container)
- no private keys baked into the image; `authorized_keys` only holds public keys (xkey, xiaokey)
- image built & pushed by GitHub Actions on push to `main` → `charlesxiao/xsshd:latest`

## Run

```bash
docker pull charlesxiao/xsshd:latest

docker run -d --name xssh --restart always \
  --log-driver json-file --log-opt max-size=10m --log-opt max-file=3 \
  -p 10022:22 charlesxiao/xsshd:latest
```

Optional extra key at runtime (without rebuilding):

```bash
docker run ... -e XSSHD_AUTHORIZED_KEYS="ssh-ed25519 AAAA... you@host" charlesxiao/xsshd:latest
```

Upgrade:

```bash
docker pull charlesxiao/xsshd:latest
docker rm -f xssh && docker run -d --name xssh --restart always \
  --log-driver json-file --log-opt max-size=10m --log-opt max-file=3 \
  -p 10022:22 charlesxiao/xsshd:latest
```

## Security notes

- `PerSourcePenalties invaliduser:30s authfail:30s noauth:10s grace-exceeded:60s crash:2m max:4h min:15s`
  → an address that fails auth is refused for 30 s, repeated hits accumulate up to 4 h.
  `PerSourcePenaltyExemptList` exempts loopback (healthcheck).
- `MaxAuthTries 3`, `MaxStartups 10:30:100`, `PerSourceMaxStartups 2`, `LoginGraceTime 20`.
- Wait: `docker` userland-proxy/NAT preserves the real client IP inside the container for published ports.
- After upgrading from ≤ v2 images, the container's host key changes (v2 baked keys into the image);
  clear the old entry on your client: `ssh-keygen -R '[host]:port'`.

## Files

| file | purpose |
|---|---|
| `Dockerfile` | image build (Alpine 3.24 + openssh) |
| `sshd_config` | full sshd policy (single source of truth) |
| `authorized_keys` | public keys allowed to log in as root |
| `entrypoint.sh` | runtime host-key generation + exec sshd `-D -e` |
| `.github/workflows/imagebuild.yml` | build & push `charlesxiao/xsshd:latest` on push to `main` |
