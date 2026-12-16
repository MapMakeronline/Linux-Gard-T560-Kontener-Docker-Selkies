#!/bin/bash
# Buduje obrazy pulpitow z warstwa "wyglad Windows" pod TYMI SAMYMI nazwami (compose bez zmian).
# Poprzedni obraz zostaje jako <tag>-przed-windows. Ponowne uruchomienie nie nakłada warstwy drugi raz.
# Powrot: docker tag selkies-qgis:<tag>-przed-windows selkies-qgis:<tag>
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
for t in ${@:-2 3 2-zosia}; do
  img=selkies-qgis:$t
  docker image inspect $img >/dev/null 2>&1 || { echo "$img: brak obrazu - pomijam"; continue; }
  if [ "$(docker image inspect -f '{{index .Config.Labels "gard.warstwa"}}' $img)" = wyglad-windows ]; then
    echo "$img: juz ma warstwe wyglad-windows"; continue; fi
  docker tag $img $img-przed-windows
  docker build -q --build-arg BASE=$img-przed-windows -t $img . >/dev/null
  echo "$img: zbudowany ($(docker image inspect -f '{{.Id}}' $img | cut -c8-19)), poprzedni: $img-przed-windows"
done
