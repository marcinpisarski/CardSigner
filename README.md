# Podpisz kwalifikowanie (PAdES)

Program powstał, aby umożliwić **podpisywanie plików PDF kwalifikowanym
certyfikatem EuroCert na Linuksie**. Daje okno z podglądem dokumentu, wyborem
miejsca i treści pieczątki oraz pozycję w menu KDE. Podpis ma format
PAdES-B-B (bez kwalifikowanego znacznika czasu).

Wersja 1.3.0, autor: marcinpisarski.

> **Ważne:** do obsługi karty EuroCert potrzebna jest **poprawka (patch)
> biblioteki OpenSC**. Bez niej karta pokazuje certyfikaty i klucze, ale nie
> widzi PIN-u, więc podpisać się nie da. Instalacja poprawki jest opisana
> niżej. Poprawka została zgłoszona do projektu OpenSC jako
> [pull request #4087](https://github.com/OpenSC/OpenSC/pull/4087).

## Sprzęt, na którym działa

| Element | Dane |
|---|---|
| Karta | Atos CardOS V5.3, certyfikat kwalifikowany EuroCert, klucz RSA 3072 |
| ATR karty | `3b:d2:18:00:81:31:fe:58:c9:03:16` |
| Czytnik | Gemalto GemPC Key (USB `08e6:3438`) |
| System | CachyOS (Arch Linux), KDE Plasma na Waylandzie |
| Biblioteki | OpenSC 0.27.1, OpenSSL 3.5, pyHanko 0.38.2 |

Inne karty, czytniki i dystrybucje nie były sprawdzane. Sterowniki SafeNet
(`libeToken`) tej karty nie widzą, dlatego program korzysta z OpenSC.

## Poprawka OpenSC

### Co jest nie tak w OpenSC 0.27.1

- Karta na odczyt listy PIN-ów (`READ RECORD`) odpowiada danymi i kodem
  `62 82` („koniec rekordu przed przeczytaniem Le bajtów”). Sterownik CardOS
  uznaje to za błąd i gubi PIN.
- Kody błędnego PIN-u (`63 Cx`) i zablokowanego PIN-u (`69 83`) też nie są
  rozpoznawane, więc zamiast „błędny PIN” pojawia się ogólny błąd.

### Dwie wersje poprawki

- `opensc/cardos-6282.patch` w tym repozytorium: dla wydania **0.27.1**,
  zmienia tylko sterownik CardOS (`src/libopensc/card-cardos.c`). Tej wersji
  używa program.
- [PR #4087](https://github.com/OpenSC/OpenSC/pull/4087), „cardos: use ISO 7816
  status words as fallback; accept 6282 in READ RECORD”: dla gałęzi rozwojowej
  OpenSC, ogólniejsza (zmienia też `iso7816.c`) i z testem jednostkowym.
  Stan na 01.01.2027: otwarty, czeka na przegląd.

Gdy poprawka trafi do wydania OpenSC dostępnego w dystrybucji, ręczne budowanie
przestanie być potrzebne (po sprawdzeniu z kartą).

## Instalacja

### 1. Pakiety i usługa kart

    sudo pacman -S --needed base-devel git pcsclite ccid openssl-3 zlib readline \
        poppler python python-pyqt6 qt6-svg noto-fonts
    sudo systemctl enable --now pcscd.socket

### 2. Repozytorium programu

Repozytorium jest prywatne, więc trzeba być zalogowanym do GitHuba.

    git clone https://github.com/marcinpisarski/podpisz-pades.git ~/Projekty/podpisz-pades

### 3. OpenSC z poprawką

Instaluje się w `~/.local/opensc-eurocert`. **Systemowy OpenSC zostaje bez
zmian.** OpenSC budujemy z OpenSSL 3 (z OpenSSL 4 kompilacja się nie udaje).

    mkdir -p ~/build && cd ~/build
    git clone --depth 1 --branch 0.27.1 https://github.com/OpenSC/OpenSC.git
    cd OpenSC
    git apply ~/Projekty/podpisz-pades/opensc/cardos-6282.patch

    p="$HOME/.local/opensc-eurocert"
    export PKG_CONFIG_PATH=/usr/lib/openssl-3/pkgconfig
    ./bootstrap
    ./configure --prefix="$p" --sysconfdir="$p/etc" \
        --disable-doc --disable-man --disable-tests --disable-openpace \
        --with-completiondir="$p/share/bash-completion" \
        OPENSSL_CFLAGS="-I/usr/include/openssl-3" \
        OPENSSL_LIBS="-L/usr/lib/openssl-3 -lcrypto"
    make -j"$(nproc)"
    make install p11kitdir="$p/share/p11-kit" \
        CVCDIR="$p/etc/eac/cvc" X509DIR="$p/etc/eac/x509"

Bez zmiennych przy `make install` instalacja próbuje pisać do katalogów
systemowych i kończy się błędem braku dostępu.

Sprawdzenie (czytnik z kartą włożony, PIN nie jest potrzebny):

    ~/.local/opensc-eurocert/bin/pkcs15-tool --list-pins

Na liście powinien być PIN. Pusta lista oznacza, że poprawka nie działa.

### 4. Środowisko Pythona

    python -m venv ~/.local/pyhanko-eurocert
    ~/.local/pyhanko-eurocert/bin/pip install \
        "pyhanko[pkcs11,opentype]==0.38.2" pyhanko-cli pikepdf pillow

### 5. Program

    cd ~/Projekty/podpisz-pades
    ./install.sh

Skrypt kopiuje program do `~/.local/bin` i dodaje pozycję w menu KDE.

## Użycie

- menu prawego przycisku na pliku PDF: „Podpisz kwalifikowanie (PAdES)”
- terminal: `podpisz-pades plik.pdf [wynik.pdf]`

W oknie można:

- wskazać i przeskalować pieczątkę na stronie albo ją wyłączyć,
- powiększać i przesuwać podgląd,
- wybrać czas podpisu: zegar komputera, serwer NTP (domyślnie
  `tempus1.gum.gov.pl`) albo własna data,
- zmienić dopisek do nazwy pliku (domyślnie `_podpisany`),
- usunąć właściwości pliku (tylko dla niepodpisanych),
- w Ustawieniach: ustawić treść i grafikę pieczątki oraz zobaczyć czytnik
  i certyfikaty.

Przed pytaniem o PIN program sprawdza, czy czytnik z kartą jest podłączony.
PIN wpisuje się tylko w oknie programu lub w terminalu; nie jest zapisywany.
**Kilka błędnych prób blokuje kartę.**

## Karta i certyfikat

Gdy jest jeden certyfikat kwalifikowany (niezaprzeczalność), program wybiera
go sam. Gdy certyfikatów do podpisu jest kilka (na jednej karcie lub w kilku
czytnikach), w panelu bocznym pojawia się lista wyboru. Okno PIN-u pokazuje
nazwę, wystawcę i kartę, której PIN trzeba wpisać. Wybór zapamiętuje się w
`~/.config/podpisz-pades.json`:

    "card": {"token": "etykieta karty", "key_id": "identyfikator w hex"}

Numer karty zostaje w tym pliku i nie trafia do repozytorium. W terminalu
program pyta o numer certyfikatu z listy. Obsługi kilku certyfikatów nie
sprawdzono na prawdziwych kartach.

## Pliki PDF z hasłem

Program prosi o hasło (to nie jest PIN karty) i pokazuje podgląd. Podpisany
plik pozostaje zaszyfrowany tym samym hasłem. Hasło nie jest zapisywane; na
czas pracy okna powstaje odszyfrowana kopia do podglądu w prywatnym katalogu
tymczasowym, usuwanym po zamknięciu programu.

Plik `pyhanko.yml` jest potrzebny tylko, jeśli chcesz używać narzędzia
`pyhanko` bez tego programu. Uzupełnij w nim ścieżkę modułu, etykietę karty
i identyfikator certyfikatu. Karta nie obsługuje `SHA256-RSA-PKCS`, dlatego
potrzebne jest `raw-mechanism: true`.
