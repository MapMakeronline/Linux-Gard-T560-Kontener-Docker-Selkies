# Wygląd Windows 11 dla pulpitów Selkies (XFCE)

Pulpity Selkies (obraz linuxserver/webtop z XFCE, bez GPU) przerobione tak, żeby wyglądały i działały jak Windows 11.
Lekkie: bez kompozytora, przezroczystości i animacji, więc nie zwiększa obciążenia procesora przy kodowaniu obrazu.

## Co zmienia
- **Pasek zadań** na dole, jasny (#F3F3F3), 48 px, wyrównany do lewej: przycisk Start, wtyczka `docklike`
  (przypięte i otwarte programy w jednej ikonie, kropka pod uruchomionym, podgląd okien), zasobnik, głośność, zegar, „pokaż pulpit”.
- **Menu Start** (Whisker): wyszukiwarka u góry, siatka ulubionych (Chromium, Pliki, QGIS, skróty z pulpitu użytkownika, Terminal), kategorie z boku.
- **Motyw okien i GTK**: Fluent-Light (kwadratowe przyciski), ikony Win11, kursor We10XOS, czcionka Selawik (zamiennik Segoe UI).
- **Pliki (Thunar) jak Eksplorator**: drzewo folderów, widok szczegółów, bez paska menu.
- **Powiadomienia** w prawym dolnym rogu, **przyciąganie okien** do krawędzi, tapeta GARD, ikony pulpitu 48 px.
- **Skróty**: Win (menu), Win+D, Win+E, Win+L, Win+strzałki, Ctrl+Shift+Esc.

## Pliki
| Plik | Do czego |
|---|---|
| `zbuduj-pakiet.sh` | pobiera motywy z oryginalnych źródeł i składa `pakiet/` (nie jest w repozytorium) |
| `wdroz-kontener.sh <kontener>` | wdraża na **działającym** pulpicie: pakiety apt, pliki, ustawienia |
| `wdroz-uzytkownik.sh` | część uruchamiana w kontenerze jako `abc` (xfconf, pasek, odświeżenie) |
| `wdroz-wylaczone.sh` | wyłączone pulpity: start → wdrożenie → stop; czyta linie `login port` (jak `porty.txt`) |
| `gard/pasek-windows.tar.bz2` | układ paska zapisany przez `xfce4-panel-profiles` |
| `gard/gtk.css` | mniejsze ikony głośności/mikrofonu, podpisy ikon na pulpicie |
| `zasoby/` | ikona Start, tapeta i skrypt, który ją generuje |

## Użycie
```bash
./zbuduj-pakiet.sh                          # raz, ok. 105 MB w pakiet/
./wdroz-kontener.sh selkies-<login>         # pojedynczy działający pulpit
grep -E '^(login1|login2) ' porty.txt | ./wdroz-wylaczone.sh   # wyłączone pulpity
```
- Przed `wdroz-wylaczone.sh` wstrzymaj automatyczne wyłączanie (`WLACZONE=""` w `/etc/gard-pulpity/ustawienia.conf`),
  inaczej usługa zatrzyma świeżo uruchomiony pulpit w ciągu minuty. Po wdrożeniu przywróć `WLACZONE="*"`.
- Kopia ustawień sprzed zmiany: `~/.config/xfce4/xfconf/kopia-przed-windows-<data>` w każdym pulpicie.
- Pakiety `xfce4-docklike-plugin` i `xfce4-panel-profiles` są w obrazach od `stos/obraz-windows/` (16.12.2026). `wdroz-kontener.sh` doinstalowuje je tylko, gdy kontener jest jeszcze na starym obrazie:
  wtedy przetrwają stop/start, ale nie odtworzenie kontenera.

## Źródła i licencje
Fluent-gtk-theme i Fluent-icon-theme (vinceliuice), Win11-icon-theme i We10XOS-cursors (yeyushengfan258), wszystkie GPL-3.0;
Selawik (Microsoft, OFL). Licencje są kopiowane do katalogów motywów w `pakiet/`.
