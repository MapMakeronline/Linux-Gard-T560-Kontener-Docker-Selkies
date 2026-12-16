#!/bin/bash
# Wdraza wyglad na wylaczonych pulpitach: start -> zmiany -> stop (o ile nikt sie nie polaczyl)
D=$(dirname "$(readlink -f "$0")")
while read -r user port; do
  c="selkies-$(echo "$user" | tr 'A-Z_.' 'a-z--')"
  st=$(docker inspect -f '{{.State.Running}}' $c 2>/dev/null) || { echo "$c: brak kontenera"; continue; }
  [ "$st" = "true" ] && { echo "$c: dziala - pomijam (zrobic osobno)"; continue; }
  echo "== $c ($(date +%T))"
  docker start $c >/dev/null && sleep 15
  "$D/wdroz-kontener.sh" $c 2>&1 | grep -E 'OK|BRAK|rror' | tr '\n' ' '; echo
  n=$(ss -Htn state established "( sport = :$port )" | wc -l)
  if [ "$n" -gt 0 ]; then echo "$c: ktos sie polaczyl ($n) - zostawiam wlaczony"; else docker stop -t 30 $c >/dev/null && echo "$c: wylaczony"; fi
done
