# CardSigner

[English](README.en.md) · **Polski**

**CardSigner – Simple PDF Signing.** Polecenie w terminalu to `cardsigner`
(dawne `podpisz-pades` nadal działa).

Program do **podpisywania plików PDF kartą kryptograficzną na Linuksie**
(PAdES: B-B, B-T lub B-LT). Daje okno z podglądem dokumentu, wyborem miejsca
i treści pieczątki oraz pozycję w menu KDE. Powstał, aby umożliwić
podpisywanie kwalifikowanym certyfikatem EuroCert.

Wersja 1.7.0, autor: marcinpisarski.

> **Poprawka (patch) OpenSC jest potrzebna tylko dla kart EuroCert** (Atos
> CardOS V5.3). Bez niej taka karta pokazuje certyfikaty i klucze, ale nie
> widzi PIN-u. Poprawka została zgłoszona do projektu OpenSC jako
> [pull request #4087](https://github.com/OpenSC/OpenSC/pull/4087).
>
> **Dla innych kart** poprawka raczej nie jest potrzebna: wystarczy systemowy
> OpenSC albo moduł PKCS#11 od producenta karty, a program służy wtedy jako
> zwykłe narzędzie do podpisywania. Nie sprawdzono tego z innymi kartami.
> Podpisywanie plikiem `.p12`/`.pfx`, bez karty, nie jest obsługiwane.

## Zrzuty ekranu

Dane na zrzutach (osoba, karta, urząd certyfikacji) są przykładowe.

![Okno programu z podglądem dokumentu i pieczątką](docs/okno-pl.png)

| Ustawienia: podpis | Ustawienia: pieczątka |
|---|---|
| ![Ustawienia podpisu](docs/ustawienia-podpis.png) | ![Edytor pieczątki](docs/ustawienia-pieczatka.png) |

Okno PIN pokazuje, którego certyfikatu i karty dotyczy:

<img src="docs/pin.png" alt="Okno PIN" width="360">

<details>
<summary>English version</summary>

![Main window in English](docs/okno-en.png)

</details>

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

## Poprawka OpenSC (tylko karty EuroCert)

### Co jest nie tak w OpenSC 0.27.1

- Karta na odczyt listy PIN-ów (`READ RECORD`) odpowiada danymi i kodem
  `62 82` („koniec rekordu przed przeczytaniem Le bajtów”). OpenSC uznaje to
  za błąd i gubi PIN.
- Sterownik CardOS nie rozpoznaje kodu błędnego PIN-u (`63 Cx`), więc zamiast
  „błędny PIN” pojawia się ogólny błąd.

### Co zmienia poprawka

`opensc/cardos-6282.patch` to kod biblioteki z
[PR #4087](https://github.com/OpenSC/OpenSC/pull/4087), „cardos: use ISO 7816
status words as fallback; accept 6282 in READ RECORD”, nałożony na wydanie
**0.27.1**:

- `card-cardos.c`: kody nieznane sterownikowi CardOS są tłumaczone według
  ISO 7816,
- `iso7816.c`: odczyt rekordu z kodem `62 82` i danymi jest udany.

W PR jest też test jednostkowy. Stan na 01.01.2027: otwarty, czeka na przegląd.

Gdy poprawka trafi do wydania OpenSC dostępnego w dystrybucji, ręczne budowanie
przestanie być potrzebne (po sprawdzeniu z kartą).

## Instalacja z paczek (Arch, CachyOS, Manjaro)

W `packaging/arch/` są dwa przepisy `PKGBUILD`. Nie ma ich (jeszcze) w AUR.

- `cardsigner`: program w `/usr/bin`, z systemowym Pythonem i menu KDE,
- `opensc-cardos-6282`: **tylko dla kart EuroCert**, OpenSC z poprawką w
  `/opt/opensc-cardos-6282`, obok systemowego.

Program korzysta z `python-pyhanko`, które jest w AUR, więc najpierw zainstaluj
je pomocnikiem AUR:

    yay -S --needed python-pyhanko
    git clone https://github.com/marcinpisarski/CardSigner.git
    (cd CardSigner/packaging/arch/cardsigner && makepkg -si)
    (cd CardSigner/packaging/arch/opensc-cardos-6282 && makepkg -si)   # EuroCert
    sudo systemctl enable --now pcscd.socket

Jeśli wcześniej instalowałeś program przez `install.sh`, kopie w `~/.local/bin`
mają pierwszeństwo przed paczką; usuń je, gdy chcesz używać paczki.

## Instalacja ręczna

Sprawdzone tylko na CachyOS (Arch). Polecenia dla pozostałych dystrybucji
nie były uruchamiane; daj znać, jeśli coś nie działa.

### 1. Pakiety i usługa kart

Arch, CachyOS, Manjaro:

    sudo pacman -S --needed base-devel git pcsclite ccid openssl-3 zlib readline \
        poppler python python-pyqt6 qt6-svg opensc noto-fonts
    sudo systemctl enable --now pcscd.socket

Debian, Ubuntu, Mint (potem to samo polecenie `systemctl`):

    sudo apt install build-essential git autoconf automake libtool pkg-config \
        libssl-dev libpcsclite-dev zlib1g-dev libreadline-dev pcscd libccid opensc \
        poppler-utils python3-venv python3-pyqt6 python3-pyqt6.qtsvg fonts-noto-core

Fedora:

    sudo dnf install gcc make git autoconf automake libtool pkgconf-pkg-config \
        openssl-devel pcsc-lite pcsc-lite-devel pcsc-lite-ccid zlib-devel \
        readline-devel opensc poppler-utils python3-pyqt6 qt6-qtsvg \
        google-noto-sans-fonts

openSUSE:

    sudo zypper install gcc make git autoconf automake libtool pkg-config \
        libopenssl-devel pcsc-lite pcsc-lite-devel pcsc-ccid zlib-devel \
        readline-devel opensc poppler-tools python3-PyQt6 noto-sans-fonts

### 2. Repozytorium programu

    git clone https://github.com/marcinpisarski/CardSigner.git ~/Projekty/CardSigner

### 3. OpenSC z poprawką (tylko karty EuroCert)

**Inne karty: pomiń ten krok.** Program znajdzie systemowy OpenSC.

Instaluje się w `~/.local/opensc-eurocert`. **Systemowy OpenSC zostaje bez
zmian.** OpenSC budujemy z OpenSSL 3 (z OpenSSL 4 kompilacja się nie udaje).

Poniższe polecenia są dla Archa. **W innych dystrybucjach**, gdzie systemowy
OpenSSL to wersja 3, pomiń linię `export PKG_CONFIG_PATH=...` oraz
`OPENSSL_CFLAGS` i `OPENSSL_LIBS`.

    mkdir -p ~/build && cd ~/build
    git clone --depth 1 --branch 0.27.1 https://github.com/OpenSC/OpenSC.git
    cd OpenSC
    git apply ~/Projekty/CardSigner/opensc/cardos-6282.patch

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
        "pyhanko[pkcs11,opentype]==0.38.2" pyhanko-cli pikepdf pillow aiohttp

### 5. Program

    cd ~/Projekty/CardSigner
    ./install.sh

Skrypt kopiuje program do `~/.local/bin`, grafiki do
`~/.local/share/podpisz-pades/grafiki` i dodaje pozycję w menu KDE.

## Która biblioteka karty jest używana

Program szuka modułu PKCS#11 w tej kolejności:

1. plik wskazany w **Ustawienia → Czytnik i certyfikaty → „Biblioteka karty”**
   (nadpisuje wszystko; puste pole oznacza wybór automatyczny),
2. OpenSC z poprawką w `~/.local/opensc-eurocert`,
3. OpenSC z paczki `opensc-cardos-6282` w `/opt`,
4. systemowy OpenSC: `/usr/lib`, `/usr/lib64`, `/usr/lib/*-linux-gnu` (także
   ich podkatalogi `pkcs11`), `/usr/local/lib`, NixOS.

To samo okno pokazuje, który plik jest teraz używany. Ustawienie zapisuje się w
`~/.config/podpisz-pades.json` jako `pkcs11_module`. Wskazuj tylko biblioteki z
zaufanego źródła: program ją uruchamia i przekazuje jej PIN.

Inne programy (Okular, przeglądarki) mają własne ustawienia i nie korzystają z
tego wyboru. Menu prawego przycisku działa w KDE; w innych środowiskach użyj
terminala lub `~/.local/bin/podpisz-pades-gui plik.pdf`.

## Użycie

- menu prawego przycisku na pliku PDF: „CardSigner – Simple PDF Signing”
- terminal: `cardsigner plik.pdf [wynik.pdf]`

W oknie można:

- wskazać i przeskalować pieczątkę na stronie albo ją wyłączyć,
- powiększać i przesuwać podgląd,
- wybrać czas podpisu: zegar komputera, serwer NTP (domyślnie
  `tempus1.gum.gov.pl`) albo własna data,
- zmienić dopisek do nazwy pliku (domyślnie `_podpisany`),
- usunąć właściwości pliku (tylko dla niepodpisanych),
- w Ustawieniach: ustawić treść i grafikę pieczątki (jest kilka gotowych),
  poziom podpisu, domyślne usuwanie właściwości oraz zobaczyć czytnik
  i certyfikaty.

Przed pytaniem o PIN program sprawdza, czy czytnik z kartą jest podłączony.
PIN wpisuje się tylko w oknie programu lub w terminalu; nie jest zapisywany.
**Kilka błędnych prób blokuje kartę.**

## Tryb terminalowy

    cardsigner plik.pdf                 # wynik: plik_podpisany.pdf
    cardsigner plik.pdf wynik.pdf       # własna nazwa wyniku

Jeśli powłoka nie znajduje polecenia, użyj `~/.local/bin/cardsigner`.

Program pyta kolejno o:

1. **hasło do pliku PDF**, tylko gdy plik jest zabezpieczony (puste przerywa),
2. **numer certyfikatu**, tylko gdy na karcie lub w czytnikach jest ich kilka,
3. **PIN karty** (nie jest wyświetlany; pusty przerywa).

PIN i hasło można wpisać tylko interaktywnie; nie ma na nie opcji w wierszu
poleceń.

Czym różni się od okna:

- podpis jest **niewidoczny** (bez pieczątki na stronie),
- domyślna nazwa to `_podpisany` (`_signed` po angielsku), a gdy taki plik już
  jest, dopisywany jest numer; dopisek z Ustawień nie jest używany,
- istniejącego pliku wskazanego jako wynik program nie nadpisze,
- właściwości pliku nie są usuwane,
- czas z serwera NTP, poziom podpisu (B-B, B-T, B-LT), adres TSA i treść
  „powód” oraz „miejsce” pochodzą z ustawień okna.

Język można wymusić dla jednego wywołania:

    PODPISZ_PADES_LANG=en cardsigner plik.pdf

Kilka plików po kolei (PIN trzeba podać przy każdym):

    for f in *.pdf; do cardsigner "$f" || break; done

Kod wyjścia różny od zera oznacza błąd, także błędny PIN. Dzięki `|| break`
pętla wtedy się zatrzymuje, zamiast pytać o PIN dla kolejnych plików.

## Język / Language

Polski i angielski. Domyślnie według języka systemu (polski dla `pl_*`,
inaczej angielski); można go wymusić w Ustawienia → Podpis → „Język /
Language” (działa po ponownym uruchomieniu). Język obejmuje też domyślny
dopisek do nazwy (`_podpisany` / `_signed`) i teksty pieczątki.

Tłumaczenie jest w `lang/en.json` (klucz to tekst polski).

## Poziom podpisu i znacznik czasu

| Poziom | Co zawiera | Wymaga |
|---|---|---|
| B-B (domyślny) | sam podpis | tylko karty |
| B-T | podpis i znacznik czasu | serwera TSA |
| B-LT | B-T oraz certyfikaty i listy CRL potrzebne do walidacji po latach | serwera TSA i internetu |

Adres serwera znacznika czasu (TSA, to nie serwer NTP) podaje dostawca usługi;
kwalifikowany znacznik czasu jest zwykle płatny. Login i hasło można podać
w adresie (`https://login:haslo@serwer/`), ale zapisują się wtedy jawnym
tekstem w `~/.config/podpisz-pades.json`. Znacznik czasu poświadcza faktyczną
chwilę podpisu, także gdy w programie wpisano własną datę.

W B-LT łańcuch kończy się na urzędzie wydającym certyfikat, jeśli ten nie
wskazuje swojego wydawcy (tak jest w EuroCert), a unieważnienie sprawdzane jest
na listach CRL (bez OCSP). B-T i B-LT przetestowano na testowym urzędzie
i serwerze czasu, **nie z prawdziwą usługą TSA**.

## Karta i certyfikat

Gdy jest jeden certyfikat kwalifikowany (niezaprzeczalność), program wybiera
go sam. Gdy certyfikatów do podpisu jest kilka (na jednej karcie lub w kilku
czytnikach), w panelu bocznym pojawia się lista wyboru. Okno PIN-u pokazuje
nazwę, wystawcę i kartę, której PIN trzeba wpisać. Wybór zapamiętuje się w
`~/.config/podpisz-pades.json`:

    "card": {"token": "etykieta karty", "key_id": "identyfikator w hex", "serial": "numer seryjny karty w hex"}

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

## Licencja

Program: [GPL-3.0](LICENSE). Łatka `opensc/cardos-6282.patch` to kod OpenSC i
pozostaje na jego licencji, LGPL-2.1-or-later.
