#!/bin/bash
# Uzycie: wdroz-kontener.sh <nazwa-kontenera>   (kontener musi dzialac)
set -e
C=$1; D=$(dirname "$(readlink -f "$0")"); P=$D/pakiet
U=$(docker inspect $C --format '{{range .Config.Env}}{{println .}}{{end}}' | sed -n 's/^TITLE=Pulpit Linux - //p')
# pakiety (do czasu przebudowy obrazu: trwale do odtworzenia kontenera)
docker exec $C sh -c 'dpkg -s xfce4-docklike-plugin xfce4-panel-profiles >/dev/null 2>&1 || { apt-get update -qq >/dev/null 2>&1; DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends xfce4-docklike-plugin xfce4-panel-profiles >/dev/null 2>&1; }; dpkg -s xfce4-docklike-plugin >/dev/null && echo PAKIETY_OK'
[ -n "$U" ] && docker exec $C chfn -f "$U" abc >/dev/null 2>&1 || true
docker exec -u abc $C mkdir -p /config/.local/share /config/.config/gard-profile
tar -C $P/share -cf - . | docker exec -i -u abc $C tar -C /config/.local/share -xf -
tar -C $P/gard -cf - . | docker exec -i -u abc $C tar -C /config/.config/gard-profile -xf -
docker exec -i -u abc $C bash < $D/wdroz-uzytkownik.sh
