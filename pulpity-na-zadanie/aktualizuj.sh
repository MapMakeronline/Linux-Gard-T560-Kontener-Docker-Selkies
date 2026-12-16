#!/bin/bash
# GARD pulpity: aktualizacja programu + regula bezczynnosci (10.12.2026). Uruchamiac: sudo bash aktualizuj.sh
set -euo pipefail
cd "$(dirname "$0")"
U=/etc/gard-pulpity/ustawienia.conf
cp -a /usr/local/lib/gard-pulpity/gard-pulpity.py /usr/local/lib/gard-pulpity/gard-pulpity.py.przed-bezczynnosc-$(date +%Y%m%d-%H%M)
install -m 755 gard-pulpity.py /usr/local/lib/gard-pulpity/gard-pulpity.py
grep -q '^BEZCZYNNOSC_OBJETE=' $U || cat >> $U <<'K'
# pulpit polaczony, ale bez ruchu myszy i klawiatury: ostrzezenie na pulpicie, potem wylaczenie
# BEZCZYNNOSC_OBJETE: nazwy kontenerow albo "*"; PROG_BEZCZYNNOSCI_MINUT: po ilu minutach
BEZCZYNNOSC_OBJETE="selkies-uzytkownik1"
PROG_BEZCZYNNOSCI_MINUT=5
K
systemctl restart gard-pulpity-start.service
sleep 1; systemctl is-active gard-pulpity-start.service
/usr/local/sbin/gard-pulpity stan | tail -4
