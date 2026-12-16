# GARD 10.12.2026: zapis "Dziennika komunikatow" QGIS (ostrzezenia, bledy, bledy wtyczek Pythona) do pliku.
# Uruchamiane przez PYQGIS_STARTUP przy kazdym starcie QGIS. Plik: ~/.local/share/QGIS/qgis-dziennik.log
import os, datetime
try:
    from qgis.core import QgsApplication, Qgis
    _plik = os.path.expanduser("~/.local/share/QGIS/qgis-dziennik.log")
    os.makedirs(os.path.dirname(_plik), exist_ok=True)
    try:
        if os.path.getsize(_plik) > 20 * 1024 * 1024:          # max ok. 20 MB, potem jedna kopia .1
            os.replace(_plik, _plik + ".1")
    except OSError:
        pass
    _poziom = {Qgis.Info: "INFO", Qgis.Warning: "OSTRZEZENIE", Qgis.Critical: "BLAD", Qgis.Success: "OK"}
    def _zapisz(tekst, kategoria, poziom):
        try:
            with open(_plik, "a", encoding="utf-8") as f:
                f.write(f"{datetime.datetime.now():%Y-%m-%d %H:%M:%S} [{_poziom.get(poziom, poziom)}] {kategoria}: {tekst}\n")
        except Exception:
            pass
    QgsApplication.messageLog().messageReceived.connect(_zapisz)
    _zapisz(f"--- start QGIS {Qgis.version()} ---", "GARD", Qgis.Info)
except Exception as e:
    print("gard_qgis_log:", e)
