# CardSigner

**English** · [Polski](README.pl.md)

**CardSigner – Simple PDF Signing.** The terminal command is `cardsigner`
(the old name `podpisz-pades` still works).

A program for **signing PDF files with a smart card on Linux** (PAdES: B-B,
B-T or B-LT). It offers a window with a document preview, a choice of stamp
position and content, and a KDE menu entry. It was written to make signing with
a EuroCert qualified certificate possible.

Version 1.7.0, author: marcinpisarski.

> **The OpenSC patch is needed only for EuroCert cards** (Atos CardOS V5.3).
> Without it such a card shows its certificates and keys but not the PIN. The
> patch has been submitted to OpenSC as
> [pull request #4087](https://github.com/OpenSC/OpenSC/pull/4087).
>
> **Other cards** most likely do not need the patch: the system OpenSC or the
> card vendor's PKCS#11 module is enough, and the program then works as an
> ordinary signing tool. This has not been tested with other cards.
> Signing with a `.p12`/`.pfx` file, without a card, is not supported.

## Screenshots

The data in the screenshots (person, card, certification authority) is made up.

![Main window with the document preview and stamp](docs/okno-en.png)

| Settings: signature | Settings: stamp |
|---|---|
| ![Signature settings](docs/ustawienia-podpis-en.png) | ![Stamp editor](docs/ustawienia-pieczatka-en.png) |

The PIN window shows which certificate and card it refers to:

<img src="docs/pin-en.png" alt="PIN window" width="360">

## Tested hardware

| Item | Details |
|---|---|
| Card | Atos CardOS V5.3, EuroCert qualified certificate, RSA 3072 key |
| Card ATR | `3b:d2:18:00:81:31:fe:58:c9:03:16` |
| Reader | Gemalto GemPC Key (USB `08e6:3438`) |
| System | CachyOS (Arch Linux), KDE Plasma on Wayland |
| Libraries | OpenSC 0.27.1, OpenSSL 3.5, pyHanko 0.38.2 |

Other cards, readers and distributions have not been tested. The SafeNet
drivers (`libeToken`) do not see this card, so the program uses OpenSC.

## OpenSC patch (EuroCert cards only)

### What is wrong in OpenSC 0.27.1

- When the PIN list is read (`READ RECORD`), the card returns data with status
  `62 82` ("end of record reached before reading Le bytes"). OpenSC treats it as
  an error and loses the PIN.
- The CardOS driver does not recognise the wrong-PIN status (`63 Cx`), so a
  generic error appears instead of "wrong PIN".

### What the patch changes

`opensc/cardos-6282.patch` is the library code from
[PR #4087](https://github.com/OpenSC/OpenSC/pull/4087), "cardos: use ISO 7816
status words as fallback; accept 6282 in READ RECORD", applied on top of release
**0.27.1**:

- `card-cardos.c`: status words unknown to the CardOS driver are interpreted
  according to ISO 7816,
- `iso7816.c`: reading a record that returns `62 82` with data succeeds.

The PR also contains a unit test. As of 2027-01-01 it is open, awaiting review.

Once the patch reaches an OpenSC release packaged by your distribution, building
by hand will no longer be needed (after checking with the card).

## Installing from packages (Arch, CachyOS, Manjaro)

`packaging/arch/` holds two `PKGBUILD` recipes. They are not in the AUR (yet).

- `cardsigner`: the program in `/usr/bin`, using the system Python, plus the
  KDE menu entry,
- `opensc-cardos-6282`: **EuroCert cards only**, patched OpenSC in
  `/opt/opensc-cardos-6282`, next to the system one.

The program needs `python-pyhanko`, which lives in the AUR, so install it first
with an AUR helper:

    yay -S --needed python-pyhanko
    git clone https://github.com/marcinpisarski/CardSigner.git
    (cd CardSigner/packaging/arch/cardsigner && makepkg -si)
    (cd CardSigner/packaging/arch/opensc-cardos-6282 && makepkg -si)   # EuroCert
    sudo systemctl enable --now pcscd.socket

If you installed with `install.sh` before, the copies in `~/.local/bin` take
precedence over the package; remove them to use the package.

## Manual installation

Only CachyOS (Arch) has been tested. The commands for other distributions have
not been run; please report if something fails.

### 1. Packages and the smart card service

Arch, CachyOS, Manjaro:

    sudo pacman -S --needed base-devel git pcsclite ccid openssl-3 zlib readline \
        poppler python python-pyqt6 qt6-svg opensc noto-fonts
    sudo systemctl enable --now pcscd.socket

Debian, Ubuntu, Mint (then the same `systemctl` command):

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

### 2. Program repository

    git clone https://github.com/marcinpisarski/CardSigner.git ~/Projekty/CardSigner

### 3. Patched OpenSC (EuroCert cards only)

**Other cards: skip this step.** The program finds the system OpenSC.

It is installed into `~/.local/opensc-eurocert`. **The system OpenSC stays
untouched.** Build it with OpenSSL 3 (compilation fails with OpenSSL 4).

The commands below are for Arch. **On other distributions** whose system
OpenSSL is version 3, leave out the `export PKG_CONFIG_PATH=...` line and
`OPENSSL_CFLAGS` and `OPENSSL_LIBS`.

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

Without these variables `make install` tries to write to system directories and
fails with a permission error.

Check (reader with the card plugged in, no PIN needed):

    ~/.local/opensc-eurocert/bin/pkcs15-tool --list-pins

A PIN should be listed. An empty list means the patch is not working.

### 4. Python environment

    python -m venv ~/.local/pyhanko-eurocert
    ~/.local/pyhanko-eurocert/bin/pip install \
        "pyhanko[pkcs11,opentype]==0.38.2" pyhanko-cli pikepdf pillow aiohttp

### 5. The program

    cd ~/Projekty/CardSigner
    ./install.sh

The script copies the program to `~/.local/bin` and the stamp images to
`~/.local/share/podpisz-pades/grafiki`, and adds the KDE menu entry.

## Which smart card library is used

The program looks for a PKCS#11 module in this order:

1. the file set in **Settings → Reader and certificates → "Smart card library"**
   (overrides everything; an empty field means automatic),
2. the patched OpenSC in `~/.local/opensc-eurocert`,
3. OpenSC from the `opensc-cardos-6282` package in `/opt`,
4. the system OpenSC: `/usr/lib`, `/usr/lib64`, `/usr/lib/*-linux-gnu` (also
   their `pkcs11` subdirectories), `/usr/local/lib`, NixOS.

The same window shows which file is currently used. The setting is stored in
`~/.config/podpisz-pades.json` as `pkcs11_module`. Only choose libraries from a
trusted source: the program runs it and passes your PIN to it.

Other programs (Okular, browsers) have their own settings and do not use this
choice. The right-click menu works in KDE; elsewhere use the terminal or
`~/.local/bin/podpisz-pades-gui file.pdf`.

## Usage

- right-click a PDF file: "CardSigner – Simple PDF Signing"
- terminal: `cardsigner file.pdf [output.pdf]`

In the window you can:

- place and resize the stamp on the page, or turn it off,
- zoom and pan the preview,
- choose the signing time: computer clock, NTP server (default
  `tempus1.gum.gov.pl`) or a custom date,
- change the file name suffix (default `_signed`),
- remove file properties (unsigned files only),
- in Settings: set the stamp text and image (several are included), the
  signature level, property removal by default, and see the reader and
  certificates.

Before asking for the PIN the program checks that a reader with a card is
connected. The PIN is entered only in the program window or the terminal and is
not saved. **A few wrong attempts lock the card.**

## Terminal mode

    cardsigner file.pdf                  # result: file_signed.pdf
    cardsigner file.pdf output.pdf       # your own output name

If the shell cannot find the command, use `~/.local/bin/cardsigner`.

The program asks for, in order:

1. the **PDF password**, only if the file is protected (empty cancels),
2. the **certificate number**, only if there are several on the card or readers,
3. the **card PIN** (not echoed; empty cancels).

The PIN and password can only be typed interactively; there are no command line
options for them.

How it differs from the window:

- the signature is **invisible** (no stamp on the page),
- the default name uses `_signed` (`_podpisany` in Polish), with a number added
  if such a file exists; the suffix from Settings is not used,
- an existing file given as output is never overwritten,
- file properties are not removed,
- NTP time, signature level (B-B, B-T, B-LT), TSA address, reason and location
  come from the window settings.

The language can be forced for a single run:

    PODPISZ_PADES_LANG=en cardsigner file.pdf

Several files one after another (the PIN is needed for each):

    for f in *.pdf; do cardsigner "$f" || break; done

A non-zero exit code means an error, including a wrong PIN. Thanks to
`|| break` the loop then stops instead of asking for the PIN for further files.

## Language

Polish and English. The program follows the system language (Polish for `pl_*`,
otherwise English); you can override it in Settings → Signature →
"Język / Language" (restart required). The language also covers the default
file name suffix and the stamp text. Translations are in `lang/en.json` (the key
is the Polish text).

## Signature level and timestamp

| Level | Contains | Requires |
|---|---|---|
| B-B (default) | the signature | the card only |
| B-T | signature and timestamp | a TSA server |
| B-LT | B-T plus the certificates and CRLs needed to validate years later | a TSA server and internet access |

The timestamp server (TSA, not an NTP server) address comes from your provider;
qualified timestamps are usually paid. A login and password can be put in the
address (`https://user:password@server/`), but they are then stored in plain
text in `~/.config/podpisz-pades.json`. The timestamp attests the actual moment
of signing, even if you entered a custom date.

In B-LT the chain ends at the authority that issued the certificate if it does
not point to its own issuer (as with EuroCert), and revocation is checked
against CRLs (no OCSP). B-T and B-LT were tested against a test authority and
time server, **not a real TSA service**.

## Card and certificate

If there is one qualified certificate (non-repudiation), the program picks it.
With several signing certificates (on one card or in several readers) a list
appears in the side panel. The PIN window shows the name, issuer, card and
reader whose PIN you need to enter. The choice is remembered in
`~/.config/podpisz-pades.json`:

    "card": {"token": "card label", "key_id": "hex identifier", "serial": "card serial in hex"}

The card details stay in that file and do not go into the repository. In the
terminal the program asks for a certificate number from a list. Several
certificates have not been tested with real cards.

## Password-protected PDFs

The program asks for the password (this is not the card PIN) and shows the
preview. The signed file stays encrypted with the same password. The password is
not saved; while the window is open, a decrypted copy for the preview is kept in
a private temporary directory and removed when the program closes.

The `pyhanko.yml` file is only needed if you want to use the `pyhanko` tool
without this program. Fill in the module path, card label and certificate
identifier. The card does not support `SHA256-RSA-PKCS`, hence
`raw-mechanism: true` is required.

## Licence

The program: [GPL-3.0](LICENSE). The patch `opensc/cardos-6282.patch` is OpenSC
code and stays under its licence, LGPL-2.1-or-later.
