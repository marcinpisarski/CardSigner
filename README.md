# Podpisz kwalifikowanie (PAdES)

Podpis kwalifikowany plików PDF (PAdES-B-B) kartą EuroCert na Linuksie:
okno z podglądem i wyborem miejsca pieczątki oraz pozycja w menu KDE.

Wersja 1.2.0, autor: marcinpisarski.

## Wymagania

- Arch/CachyOS z KDE Plasma, `pcsclite`, `poppler`, `python-pyqt6`, `noto-fonts`
- OpenSC 0.27.1 z poprawką `opensc/cardos-6282.patch`, zainstalowany
  w `~/.local/opensc-eurocert` (systemowy OpenSC zostaje bez zmian)
- środowisko Pythona w `~/.local/pyhanko-eurocert`

## Instalacja

1. OpenSC (w rozpakowanych źródłach 0.27.1):

       patch -p1 < cardos-6282.patch
       ./bootstrap
       PKG_CONFIG_PATH=/usr/lib/openssl-3/pkgconfig ./configure \
           --prefix="$HOME/.local/opensc-eurocert" --disable-openpace
       make
       make install

   `make install` może wymagać wskazania katalogów systemowych w obrębie
   prefiksu (`p11kitdir`, `CVCDIR`, `X509DIR`).

2. Python:

       python -m venv ~/.local/pyhanko-eurocert
       ~/.local/pyhanko-eurocert/bin/pip install "pyhanko[pkcs11,opentype]" pyhanko-cli pikepdf

3. Program: `./install.sh`

## Karta i certyfikat

Program sam wybiera certyfikat kwalifikowany (niezaprzeczalność) z włożonej
karty. Gdy takich jest kilka, wskaż jeden w `~/.config/podpisz-pades.json`:

    "card": {"token": "etykieta karty", "key_id": "identyfikator w hex"}

Numer karty zostaje w tym pliku i nie trafia do repozytorium. W `pyhanko.yml`
(tylko dla narzędzia `pyhanko`) uzupełnij własne wartości.

## Pieczątka

Treść i grafikę ustawiasz w oknie Ustawienia → Pieczątka.

## Użycie

- menu prawego przycisku na pliku PDF: „Podpisz kwalifikowanie (PAdES)”
- terminal: `podpisz-pades plik.pdf [wynik.pdf]`

Przed pytaniem o PIN program sprawdza, czy czytnik z kartą jest podłączony.

PIN wpisuje się tylko w oknie programu lub w terminalu; nie jest zapisywany.
Kilka błędnych prób blokuje kartę.
