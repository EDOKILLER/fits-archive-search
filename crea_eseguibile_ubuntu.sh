#!/usr/bin/env bash
# =============================================================================
# Crea l'eseguibile "RicercaArchiviFITS" per Ubuntu (da fare UNA sola volta).
# L'eseguibile finale funziona senza Python, senza JupyterLab e senza pacchetti.
#
# Uso: metti questo file nella stessa cartella di ricerca_archivi.py, poi nel terminale:
#     cd <cartella con i due file>
#     bash crea_eseguibile_ubuntu.sh
# =============================================================================
set -e
cd "$(dirname "$(readlink -f "$0")")"

for f in ricerca_archivi.py openngc_compatto.csv ricerca_archivi.png; do
    [ -f "$f" ] || { echo "ERRORE: manca $f in questa cartella ($(pwd))."; exit 1; }
done

echo "=== 1/4  Strumenti di sistema (chiede la password) ==="
sudo apt update
sudo apt install -y python3-venv python3-tk

echo "=== 2/4  Ambiente Python temporaneo per la compilazione ==="
# l'ambiente viene riusato se esiste già (ricompilazioni molto più rapide)
[ -d .venv-build ] || python3 -m venv .venv-build
source .venv-build/bin/activate
python -m pip install --upgrade pip
python -m pip install numpy astropy astroquery pyvo requests keyring pyinstaller

echo "=== 3/4  Creazione dell'eseguibile (qualche minuto) ==="
pyinstaller --noconfirm --clean --onefile --windowed \
    --name RicercaArchiviFITS \
    --add-data "openngc_compatto.csv:." \
    --add-data "ricerca_archivi.png:." \
    --collect-all astropy \
    --collect-all astroquery \
    --collect-all pyvo \
    --collect-all erfa \
    --collect-all keyring \
    --collect-data astropy_iers_data \
    --collect-submodules html5lib \
    --collect-submodules bs4 \
    --copy-metadata numpy \
    --copy-metadata astropy \
    --copy-metadata astroquery \
    --copy-metadata pyvo \
    --copy-metadata requests \
    --copy-metadata keyring \
    --copy-metadata pyerfa \
    --copy-metadata astropy-iers-data \
    --copy-metadata packaging \
    --copy-metadata pyyaml \
    ricerca_archivi.py
deactivate

echo "=== Verifica dell'eseguibile (autotest) ==="
if ! ./dist/RicercaArchiviFITS --autotest > autotest.txt 2>&1; then
    cat autotest.txt
    echo
    echo "L'autotest è FALLITO: i dettagli sono in $(pwd)/autotest.txt"
    echo "L'eseguibile non è stato installato. Invia autotest.txt per la correzione."
    rm -rf build RicercaArchiviFITS.spec
    exit 1
fi
cat autotest.txt

echo "=== Prova degli archivi online (diagnostica, serve Internet) ==="
./dist/RicercaArchiviFITS --diagnostica > diagnostica.txt 2>&1 || true
grep -E "^\[(ok|ERRORE|parziale|--)\]" diagnostica.txt || true
echo "(dettagli in $(pwd)/diagnostica.txt)"

echo "=== 4/4  Installazione nella home e icona nel menu ==="
DEST="$HOME/.local/bin"
mkdir -p "$DEST" "$HOME/.local/share/applications" "$HOME/.local/share/icons/hicolor/512x512/apps"
cp ricerca_archivi.png "$HOME/.local/share/icons/hicolor/512x512/apps/ricerca-archivi-fits.png"
gtk-update-icon-cache -q "$HOME/.local/share/icons/hicolor" 2>/dev/null || true
cp dist/RicercaArchiviFITS "$DEST/RicercaArchiviFITS"
chmod +x "$DEST/RicercaArchiviFITS"

cat > "$HOME/.local/share/applications/ricerca-archivi-fits.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Ricerca archivi FITS
Comment=Cerca e scarica immagini FITS dagli archivi dei telescopi
Exec=$DEST/RicercaArchiviFITS
Icon=$HOME/.local/share/icons/hicolor/512x512/apps/ricerca-archivi-fits.png
StartupWMClass=RicercaArchiviFITS
Terminal=false
Categories=Science;Astronomy;Education;
EOF
chmod +x "$HOME/.local/share/applications/ricerca-archivi-fits.desktop"

# Copia anche sulla Scrivania (cartella Desktop o Scrivania, a seconda della lingua)
SCRIVANIA="$(xdg-user-dir DESKTOP 2>/dev/null || echo "$HOME/Scrivania")"
if [ -d "$SCRIVANIA" ]; then
    cp "$HOME/.local/share/applications/ricerca-archivi-fits.desktop" "$SCRIVANIA/"
    chmod +x "$SCRIVANIA/ricerca-archivi-fits.desktop"
    gio set "$SCRIVANIA/ricerca-archivi-fits.desktop" metadata::trusted true 2>/dev/null || true
fi

# Pulizia dei file della compilazione (l'eseguibile resta in dist/ e in ~/.local/bin)
rm -rf .venv-build build RicercaArchiviFITS.spec

echo
echo "FATTO."
echo "  Eseguibile:  $DEST/RicercaArchiviFITS   (copia anche in $(pwd)/dist/)"
echo "  Avvio:       cerca 'Ricerca archivi FITS' nel menu delle applicazioni,"
echo "               oppure doppio clic sull'icona sulla Scrivania"
echo "               (la prima volta: tasto destro -> 'Consenti avvio')."
