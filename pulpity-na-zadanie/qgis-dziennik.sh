#!/bin/bash
# GARD 10.12.2026: dziennik QGIS do pliku ~/.local/share/QGIS/qgis-dziennik.log na kazdym pulpicie Selkies.
# Uruchamiac: sudo bash qgis-dziennik.sh   (mozna powtarzac - dokonczy pulpity pominiete wczesniej)
set -euo pipefail
cd "$(dirname "$0")"; D=/srv/gard/stacks/selkies; T=$(date +%Y%m%d-%H%M)
install -D -m 644 gard_qgis_log.py /usr/share/gard/gard_qgis_log.py     # /usr/share/gard jest juz podpiety w kazdym pulpicie
if ! grep -q PYQGIS_STARTUP $D/docker-compose.yml; then
  cp -a $D/docker-compose.yml $D/docker-compose.yml.przed-qgis-dziennik-$T; cp -a $D/selkies-gen.sh $D/selkies-gen.sh.przed-qgis-dziennik-$T
  sed -i 's/\(TITLE: "Pulpit Linux - [^"]*"\)/\1, PYQGIS_STARTUP: \/usr\/share\/gard\/gard_qgis_log.py/' $D/docker-compose.yml $D/selkies-gen.sh
fi
cd $D
for s in $(docker compose config --services); do
  c=selkies-$s
  if docker inspect -f '{{range .Config.Env}}{{println .}}{{end}}' $c 2>/dev/null | grep -q PYQGIS_STARTUP; then echo "$c: juz ma dziennik"; continue; fi
  if [ "$(docker inspect -f '{{.State.Running}}' $c 2>/dev/null)" != true ]; then
    docker compose up --no-start $s >/dev/null 2>&1 && echo "$c: odtworzony (zostaje wylaczony)"; continue; fi
  port=$(docker inspect -f '{{(index (index .HostConfig.PortBindings "3000/tcp") 0).HostPort}}' $c)
  if [ "$(ss -Htn state established "( sport = :$port )" | wc -l)" -gt 0 ]; then echo "$c: POMINIETY - ktos jest polaczony (uruchom skrypt ponownie pozniej)"; continue; fi
  docker compose up -d $s >/dev/null 2>&1 && echo "$c: odtworzony i uruchomiony"
done
