# Uruchamiac w kontenerze jako abc: docker exec -i -u abc <kontener> bash < wdroz-uzytkownik.sh
# Wymaga wczesniej rozpakowanego pakietu w /config/.local/share oraz /config/.config/gard-profile
export DISPLAY=:1
for i in $(seq 1 30); do P=$(pgrep -u abc -x xfce4-session | head -1); [ -n "$P" ] && pgrep -u abc -x xfconfd >/dev/null && break; sleep 2; done
[ -z "$P" ] && { echo "BRAK SESJI XFCE"; exit 1; }
export $(tr '\0' '\n' < /proc/$P/environ | grep -E '^(DBUS_SESSION_BUS_ADDRESS|SESSION_MANAGER)=')
X=/config/.config/xfce4/xfconf
KOPIA=$X/kopia-przed-windows-$(date +%F)
[ -d "$KOPIA" ] || { cp -a $X/xfce-perchannel-xml "$KOPIA"; cp -a /config/.config/xfce4/panel "$KOPIA-panel" 2>/dev/null; [ -f /config/.config/gtk-3.0/gtk.css ] && cp /config/.config/gtk-3.0/gtk.css "$KOPIA-gtk.css"; }
q() { xfconf-query -c "$1" -p "$2" --create -t "$3" -s "$4"; }
gtk-update-icon-cache -q -f /config/.local/share/icons/Fluent-light 2>/dev/null
gtk-update-icon-cache -q -f /config/.local/share/icons/Win11-gard 2>/dev/null
fc-cache -f /config/.local/share/fonts >/dev/null 2>&1
# skroty aplikacji: Thunar z poprawna klasa okna + kopie skrotow z pulpitu do ulubionych
A=/config/.local/share/applications; mkdir -p $A
sed '/^StartupWMClass=/d; s/^\[Desktop Entry\]$/[Desktop Entry]\nStartupWMClass=thunar-real/' /usr/share/applications/thunar.desktop > $A/thunar.desktop
fav="-t string -s chromium.desktop -t string -s thunar.desktop"
[ -f /usr/share/applications/org.qgis.qgis.desktop ] && fav="$fav -t string -s org.qgis.qgis.desktop"
for f in /config/Desktop/*.desktop; do [ -f "$f" ] || continue; n=$(basename "$f"); case "$n" in QGIS*|*qgis*) continue;; esac
  id="gard-$(echo "$n" | iconv -f utf8 -t ascii//TRANSLIT | tr -cd 'A-Za-z0-9.' | tr 'A-Z' 'a-z')"; cp "$f" "$A/$id"; fav="$fav -t string -s $id"; done
fav="$fav -t string -s xfce4-terminal.desktop"
update-desktop-database $A 2>/dev/null
# pasek: wczytanie ukladu (pasek z lewej, docklike, menu Start)
xfce4-panel-profiles load /config/.config/gard-profile/pasek-windows.tar.bz2 >/dev/null 2>&1
sleep 3
xfconf-query -c xfce4-panel -p /plugins/plugin-1/favorites -rR 2>/dev/null
xfconf-query -c xfce4-panel -p /plugins/plugin-1/favorites --create $fav
# wyglad
q xsettings /Net/ThemeName string Fluent-Light
q xsettings /Net/IconThemeName string Win11-gard
q xsettings /Gtk/FontName string "Selawik 10"
q xsettings /Gtk/CursorThemeName string We10XOS-cursors
q xsettings /Gtk/CursorThemeSize int 24
q xfwm4 /general/theme string Fluent-Light
q xfwm4 /general/title_font string "Selawik Semibold 10"
q xfwm4 /general/title_alignment string left
q xfwm4 /general/button_layout string "O|HMC"
q xfwm4 /general/tile_on_move bool true
q xfwm4 /general/snap_to_border bool true
q xfwm4 /general/wrap_windows bool false
q xfwm4 /general/wrap_workspaces bool false
# skroty jak w Windows
K=xfce4-keyboard-shortcuts
q $K "/xfwm4/custom/<Super>d" string show_desktop_key
q $K "/xfwm4/custom/<Super>Left" string tile_left_key
q $K "/xfwm4/custom/<Super>Right" string tile_right_key
q $K "/xfwm4/custom/<Super>Up" string maximize_window_key
q $K "/xfwm4/custom/<Super>Down" string hide_window_key
q $K "/commands/custom/Super_L" string xfce4-popup-whiskermenu
q $K "/commands/custom/<Super>e" string thunar
q $K "/commands/custom/<Super>l" string xflock4
q $K "/commands/custom/<Primary><Shift>Escape" string xfce4-taskmanager
# pliki jak Eksplorator
q thunar /last-view string ThunarDetailsView
q thunar /last-side-pane string ThunarTreePane
q thunar /last-menubar-visible bool false
q thunar /misc-folders-first bool true
q thunar /last-statusbar-visible bool true
q thunar /misc-date-style string THUNAR_DATE_STYLE_SHORT
# powiadomienia w prawym dolnym rogu
q xfce4-notifyd /notify-location uint 3
q xfce4-notifyd /theme string Default
q xfce4-notifyd /expire-timeout int 6
# pulpit: tapeta, ikony 48 px, mniejsza czcionka
for p in $(xfconf-query -c xfce4-desktop -l | grep -E 'workspace0/last-image$'); do q xfce4-desktop $p string /config/.local/share/backgrounds/tapeta-gard-win.jpg; done
for m in $(xrandr --listmonitors 2>/dev/null | awk 'NR>1{print $NF}'); do
  q xfce4-desktop /backdrop/screen0/monitor$m/workspace0/last-image string /config/.local/share/backgrounds/tapeta-gard-win.jpg
  q xfce4-desktop /backdrop/screen0/monitor$m/workspace0/image-style int 5; done
q xfce4-desktop /backdrop/single-workspace-mode bool true
q xfce4-desktop /backdrop/single-workspace-number int 0
q xfce4-desktop /desktop-icons/icon-size uint 48
q xfce4-desktop /desktop-icons/use-custom-font-size bool true
q xfce4-desktop /desktop-icons/font-size double 9
mkdir -p /config/.config/gtk-3.0; cp /config/.config/gard-profile/gtk.css /config/.config/gtk-3.0/gtk.css
# odswiezenie paska, pulpitu i powiadomien
xfce4-panel -q 2>/dev/null; sleep 2; setsid xfce4-panel >/dev/null 2>&1 </dev/null &
xfdesktop -Q 2>/dev/null; sleep 1; setsid xfdesktop >/dev/null 2>&1 </dev/null &
pkill -u abc -x xfce4-notifyd 2>/dev/null
sleep 5
pgrep -u abc -x xfce4-panel >/dev/null && echo PANEL_OK || echo PANEL_BRAK
pgrep -u abc -x xfdesktop >/dev/null && echo PULPIT_OK || echo PULPIT_BRAK
