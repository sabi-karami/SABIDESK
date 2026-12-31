#!/usr/bin/env bash
# Installs the SABIDESK server next to whatever the machine already runs.
# It only adds its own user, services and certificate, never uses port 80, and is safe to run again.
# Port 443 must be free: it is opened for a few seconds when the certificate is issued or renewed.
set -euo pipefail

HOST=${SABIDESK_HOST:-desk.bisimonlineapp.ir}
SOURCE=${SABIDESK_SOURCE:-https://raw.githubusercontent.com/sabi-karami/SABIDESK/sabidesk/server}
VERSION=1.1.16
ZIP_SHA=0565c41affe6c3f409b0bddfaf5a24ccbf3f64f5f8e3fec250b69a0d5f6bdbcf
ZIP_URL=https://github.com/rustdesk/rustdesk-server/releases/download/$VERSION/rustdesk-server-linux-amd64.zip
STATE=/var/lib/sabidesk
APP=/opt/sabidesk
CADDY_VERSION=2.11.9
CADDY_SHA=5b8cb7faf8726a2028ad96a66e54e6e81e8f361bc6175e5d22bbd997cc5177fb
CADDY_URL=https://github.com/caddyserver/caddy/releases/download/v$CADDY_VERSION/caddy_${CADDY_VERSION}_linux_amd64.tar.gz

say() { printf '\n== %s\n' "$*"; }
die() { printf '\nSTOPPED: %s\n' "$*" >&2; exit 1; }

[ "$(id -u)" = 0 ] || die "run this as root"
[ "$(uname -m)" = x86_64 ] || die "needs a 64-bit Intel/AMD server"
for tool in curl python3 ss tar runuser; do command -v $tool >/dev/null || die "$tool is missing"; done

say "Checking the server"
free -m | sed -n 1,3p
LISTENING=$(ss -H -lntup)
echo "$LISTENING" | awk '{print $1, $5, $7}' | sort -u
for port in 443 8443 8795 21115 21116 21117 21118 21119; do
  line=$(echo "$LISTENING" | awk -v p=":$port" '{ if (substr($5, length($5) - length(p) + 1) == p) print }')
  [ -z "$line" ] && continue
  case $line in *hbbs*|*hbbr*|*sabidesk-web*) continue ;; esac
  if [ "$port" = 8795 ] && systemctl is-active -q sabidesk-account; then continue; fi
  die "port $port is already used by: $line"
done

# What the site already on this server answers, to compare before and after.
site() {
  for port in 80 443; do
    code=$(curl -sk -m 8 -o /dev/null -w '%{http_code}' "$([ $port = 80 ] && echo http || echo https)://127.0.0.1/" || true)
    echo "port $port answers $code"
  done
}
BEFORE=$(site)
echo "$BEFORE"

say "Installing files"
id sabidesk >/dev/null 2>&1 || useradd --system --home-dir $STATE --shell /usr/sbin/nologin sabidesk
install -d -m 755 $APP
install -d -m 700 -o sabidesk -g sabidesk $STATE
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl -fsSL --retry 5 --retry-all-errors --connect-timeout 15 -o "$tmp/s.zip" "$ZIP_URL" || die "could not download the relay program from GitHub"
echo "$ZIP_SHA  $tmp/s.zip" | sha256sum -c --quiet || die "the relay download is damaged"
python3 - "$tmp" <<'UNZIP'
import os, sys, zipfile
tmp = sys.argv[1]
z = zipfile.ZipFile(tmp + "/s.zip")
for n in z.namelist():
    if os.path.basename(n) in ("hbbs", "hbbr"):
        open(os.path.join(tmp, os.path.basename(n)), "wb").write(z.read(n))
UNZIP
curl -fsSL --retry 5 --retry-all-errors --connect-timeout 15 -o "$tmp/c.tgz" "$CADDY_URL" || die "could not download the web program from GitHub"
echo "$CADDY_SHA  $tmp/c.tgz" | sha256sum -c --quiet || die "the web download is damaged"
tar --no-same-owner -xzf "$tmp/c.tgz" -C "$tmp" caddy
curl -fsSL --retry 5 --retry-all-errors --connect-timeout 15 -o "$tmp/server.py" "$SOURCE/server.py" || die "could not download server.py"
python3 -c 'import ast,sys; ast.parse(open(sys.argv[1]).read())' "$tmp/server.py"
install -m 755 "$tmp/hbbs" "$tmp/hbbr" $APP/
install -m 755 "$tmp/caddy" $APP/sabidesk-web
install -m 644 "$tmp/server.py" $APP/server.py
cat > $APP/web.conf <<WEB
{
	admin off
	persist_config off
	auto_https disable_redirects
	storage file_system $STATE/web
}
https://$HOST:8443 {
	tls {
		issuer acme {
			disable_http_challenge
		}
	}
	request_body {
		max_size 1MB
	}
	handle /api/* {
		reverse_proxy 127.0.0.1:8795
	}
	respond 404
}
WEB

unit() { # name, description, memory limit, command
  cat > "/etc/systemd/system/$1.service" <<UNIT
[Unit]
Description=$2
After=network-online.target
Wants=network-online.target

[Service]
User=sabidesk
Group=sabidesk
StateDirectory=sabidesk
StateDirectoryMode=0700
WorkingDirectory=$STATE
ExecStart=$4
Restart=always
RestartSec=3
MemoryMax=$3
CPUWeight=50
LimitNOFILE=65536
NoNewPrivileges=yes
${5:-}
ProtectSystem=strict
ProtectHome=yes
PrivateTmp=yes

[Install]
WantedBy=multi-user.target
UNIT
}
unit sabidesk-id "SABIDESK ID server" 160M "$APP/hbbs -r $HOST:21117 -k _"
unit sabidesk-relay "SABIDESK relay server" 160M "$APP/hbbr -k _"
unit sabidesk-account "SABIDESK account server" 160M "/usr/bin/python3 $APP/server.py"
unit sabidesk-web "SABIDESK sign-in address" 160M "$APP/sabidesk-web run --adapter caddyfile --config $APP/web.conf" \
  "AmbientCapabilities=CAP_NET_BIND_SERVICE
Environment=HOME=$STATE GOMEMLIMIT=100MiB"

cat > /usr/local/bin/sabidesk-invite <<INVITE
#!/bin/sh
cd $STATE && exec runuser -u sabidesk -- env STATE_DIRECTORY=$STATE python3 $APP/server.py invite "\${1:-1}"
INVITE
chmod 755 /usr/local/bin/sabidesk-invite

say "Starting services"
systemctl daemon-reload
# The ID server creates the key the relay shares, so it starts first.
systemctl enable -q sabidesk-id sabidesk-relay sabidesk-account sabidesk-web
systemctl restart sabidesk-id
for _ in $(seq 20); do [ -s $STATE/id_ed25519.pub ] && break; sleep 0.5; done
[ -s $STATE/id_ed25519.pub ] || die "the ID server did not create its key: $(journalctl -u sabidesk-id -n 10 --no-pager)"
systemctl restart sabidesk-relay sabidesk-account sabidesk-web
sleep 2

if command -v ufw >/dev/null && [[ $(ufw status) == *"Status: active"* ]]; then
  ufw allow 21115:21117/tcp >/dev/null
  ufw allow 21116/udp >/dev/null
  ufw allow 443/tcp >/dev/null
  ufw allow 8443/tcp >/dev/null
fi

say "Getting the certificate (up to 90 seconds)"
HTTPS="no answer"
for _ in $(seq 30); do
  HTTPS=$(curl -fs -m 5 --resolve "$HOST:8443:127.0.0.1" "https://$HOST:8443/api/health") && break
  HTTPS="no answer"
  sleep 3
done
[ "$HTTPS" = "no answer" ] && { journalctl -u sabidesk-web -n 60 --no-pager -o cat | grep -E '"level":"(error|warn)"' | tail -5 | cut -c1-600 || true; }

say "Result"
AFTER=$(site)
if [ "$BEFORE" = "$AFTER" ]; then echo "existing site: unchanged"; else printf 'existing site CHANGED\nbefore:\n%s\nafter:\n%s\n' "$BEFORE" "$AFTER"; fi
for s in sabidesk-id sabidesk-relay sabidesk-account sabidesk-web; do echo "$s: $(systemctl is-active $s || true)"; done
echo "account service: $(curl -s -m 5 http://127.0.0.1:8795/api/health || echo no answer)"
echo "https: $HTTPS"
free -m | sed -n 2,3p
echo "public key: $(cat $STATE/id_ed25519.pub)"
