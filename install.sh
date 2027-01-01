#!/bin/sh
# Kopiuje program i menu KDE do ~/.local. OpenSC i środowisko Pythona: patrz README.
set -eu
cd "$(dirname "$0")"
bin="$HOME/.local/bin"
menu="$HOME/.local/share/kio/servicemenus"
mkdir -p "$bin" "$menu"
for f in cardsigner podpisz-pades podpisz-pades-gui podpisz-pades-podglad; do
    sed "s|/home/marcin/|$HOME/|g" "bin/$f" > "$bin/$f"
    chmod 755 "$bin/$f"
done
sed "s|/home/marcin/|$HOME/|g" kde/podpisz-pades.desktop > "$menu/podpisz-pades.desktop"
chmod 755 "$menu/podpisz-pades.desktop"
echo "Zainstalowano w $bin"
graf="$HOME/.local/share/podpisz-pades/grafiki"
mkdir -p "$graf"
cp grafiki/*.png "$graf/"
cp lang/en.json "$HOME/.local/share/podpisz-pades/"
