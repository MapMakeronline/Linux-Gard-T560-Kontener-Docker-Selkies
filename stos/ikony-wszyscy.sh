# 04.12.2026: codzienne skroty (Pliki, Poczta, Czas pracy, Zespol) na pulpitach Selkies wszystkich kont
I=/srv/gard/stacks/selkies/ikony; mkdir -p $I
L='opencloud|Pliki|https://pliki.example.com/files/spaces/personal|https://pliki.example.com/themes/opencloud/assets/favicon.svg
webmail|Poczta|https://poczta.example.com/index.php?_task=login&_action=oauth|https://cdn.jsdelivr.net/gh/homarr-labs/dashboard-icons/svg/roundcube.svg
gauzy|Czas pracy|https://czas-api.example.com/api/auth/zitadel|https://czas.example.com/favicon.ico
ever-teams|Zespół|https://zespol.example.com/|https://zespol.example.com/favicon.ico'
echo "$L" | while IFS='|' read slug name url icon; do [ -s $I/$slug.${icon##*.} ] || curl -sfL -m 15 -o $I/$slug.${icon##*.} "$icon"; done
for u in ${@:-admin1 uzytkownik1 uzytkownik2}; do
  S=/srv/selkies/$u; PD=$(grep XDG_DESKTOP_DIR $S/.config/user-dirs.dirs 2>/dev/null | grep -o 'HOME/[^"]*' | cut -d/ -f2)
  grep -qs 'XDG_DESKTOP_DIR="$HOME/"' $S/.config/user-dirs.dirs && PD=.; PD=${PD:-Desktop}; P=$S/$PD
  mkdir -p $S/.local/share/icons/gard; cp $I/* $S/.local/share/icons/gard/
  echo "$L" | while IFS='|' read slug name url icon; do
    [ -e "$P/$name.desktop" ] && continue
    printf '[Desktop Entry]\nType=Application\nName=%s\nExec=xdg-open "%s"\nIcon=/config/.local/share/icons/gard/%s.%s\nTerminal=false\n' "$name" "$url" "$slug" "${icon##*.}" > "$P/$name.desktop"; chmod +x "$P/$name.desktop"
  done
  chown -R $(id -u $u):$(id -g $u) $S/.local/share/icons $P/*.desktop
  n=$(echo selkies-$u | tr 'A-Z_.' 'a-z--')
  docker exec -u abc $n bash -c "cd /config/$PD; P=\$(pgrep -u abc xfdesktop | head -1); [ -n \"\$P\" ] && export \$(tr '\0' '\n' < /proc/\$P/environ | grep -E '^(DBUS_SESSION_BUS_ADDRESS|DISPLAY)=' | xargs); for f in *.desktop; do gio set \"\$f\" metadata::xfce-exe-checksum \"\$(sha256sum \"\$f\" | cut -d' ' -f1)\" 2>/dev/null; done"
  echo "$u -> $PD: $(ls $P/*.desktop | wc -l) ikon"
done
