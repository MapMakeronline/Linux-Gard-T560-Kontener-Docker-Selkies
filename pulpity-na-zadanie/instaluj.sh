#!/bin/bash
# GARD: pulpity Selkies na zadanie - instalacja (10.12.2026). Uruchamiac jako root:
#   sudo bash instaluj.sh           - instalacja (pilotaz: auto-wylaczanie tylko pulpitu admin1)
#   sudo bash instaluj.sh wszyscy   - auto-wylaczanie dla wszystkich pulpitow
#   sudo bash instaluj.sh cofnij    - powrot do stanu sprzed instalacji
set -euo pipefail
cd "$(dirname "$0")"
T=$(date +%Y%m%d-%H%M); C=/etc/caddy/Caddyfile; D=/srv/gard/stacks/selkies

case "${1:-}" in
wszyscy)
  sed -i 's/^WLACZONE=.*/WLACZONE="*"/' /etc/gard-pulpity/ustawienia.conf
  /usr/local/sbin/gard-pulpity stan; exit 0 ;;
cofnij)
  systemctl disable --now gard-pulpity-wylacz.timer gard-pulpity-start.service 2>/dev/null || true
  B=$(ls -t $C.przed-pulpity-na-zadanie-* 2>/dev/null | head -1)
  [ -n "$B" ] && cp -a "$B" $C && systemctl reload caddy && echo "Caddyfile przywrocony z $B"
  echo "Zatrzymane pulpity uruchom: cd $D && docker compose up -d"; exit 0 ;;
esac

# 1. konto uslugi (grupa docker: uruchamia i zatrzymuje kontenery selkies-*)
id gard-pulpity >/dev/null 2>&1 || useradd --system --no-create-home --shell /usr/sbin/nologin gard-pulpity
usermod -aG docker gard-pulpity

# 2. program, ustawienia, stan
install -D -m 755 gard-pulpity.py /usr/local/lib/gard-pulpity/gard-pulpity.py
ln -sf /usr/local/lib/gard-pulpity/gard-pulpity.py /usr/local/sbin/gard-pulpity
install -d -m 755 /etc/gard-pulpity
install -m 644 konta.txt /etc/gard-pulpity/konta.txt
[ -f /etc/gard-pulpity/ustawienia.conf ] || install -m 644 ustawienia.conf /etc/gard-pulpity/ustawienia.conf
install -d -o gard-pulpity -g gard-pulpity -m 755 /var/lib/gard-pulpity

# 3. uslugi systemd: start na zadanie + sprawdzanie co minute
cat > /etc/systemd/system/gard-pulpity-start.service <<'U'
[Unit]
Description=GARD: uruchamianie pulpitow Selkies na zadanie (127.0.0.1:8097, za Caddy i Authentikiem)
After=docker.service
Requires=docker.service
[Service]
User=gard-pulpity
ExecStart=/usr/bin/python3 -I /usr/local/lib/gard-pulpity/gard-pulpity.py start-serwer
Restart=always
RestartSec=3
[Install]
WantedBy=multi-user.target
U
cat > /etc/systemd/system/gard-pulpity-wylacz.service <<'U'
[Unit]
Description=GARD: zatrzymanie pulpitow Selkies bez polaczenia (prog w /etc/gard-pulpity/ustawienia.conf)
After=docker.service
[Service]
Type=oneshot
User=gard-pulpity
ExecStart=/usr/bin/python3 -I /usr/local/lib/gard-pulpity/gard-pulpity.py wylacz
U
cat > /etc/systemd/system/gard-pulpity-wylacz.timer <<'U'
[Unit]
Description=GARD: co minute sprawdz, ktore pulpity Selkies sa nieuzywane
[Timer]
OnCalendar=minutely
AccuracySec=5s
[Install]
WantedBy=timers.target
U
systemctl daemon-reload
systemctl enable --now gard-pulpity-start.service gard-pulpity-wylacz.timer
sleep 2; systemctl is-active --quiet gard-pulpity-start.service || { journalctl -u gard-pulpity-start -n 20; exit 1; }

# 4. Caddy: pulpit wylaczony -> strona "Uruchamiam pulpit..."
if ! grep -q '127.0.0.1:8097' $C; then
  cp -a $C $C.przed-pulpity-na-zadanie-$T
  cp Caddyfile.nowy $C
  caddy validate --config $C --adapter caddyfile >/dev/null 2>&1 || { cp -a $C.przed-pulpity-na-zadanie-$T $C; echo "BLAD Caddyfile - przywrocono"; exit 1; }
  systemctl reload caddy
fi

# 5. Selkies: wylaczone udostepnianie (w compose i w generatorze); teraz tylko pulpit pilotazowy
if ! grep -q SELKIES_ENABLE_SHARING $D/docker-compose.yml; then
  cp -a $D/docker-compose.yml $D/docker-compose.yml.przed-pulpity-na-zadanie-$T
  cp -a $D/selkies-gen.sh $D/selkies-gen.sh.przed-pulpity-na-zadanie-$T
  sed -i 's/\(TITLE: "Pulpit Linux - [^"]*"\) }/\1, SELKIES_ENABLE_SHARING: "false" }/' $D/docker-compose.yml $D/selkies-gen.sh
fi
(cd $D && docker compose up -d ania-admin 2>&1 | tail -1)

echo; /usr/local/sbin/gard-pulpity stan
echo; echo "Gotowe. Pozostale pulpity dostana wylaczone udostepnianie przy najblizszym 'docker compose up -d' (po godzinach)."
