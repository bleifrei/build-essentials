# build-essential with GNU coreutils (Ubuntu 25.10 and later)

Ubuntu now uses the Rust coreutils (uutils) by default, and the archive's `build-essential` depends on
`coreutils-from-uutils`. If you keep GNU coreutils (`coreutils-from-gnu`), installing `build-essential` would swap
them back, and without it `dpkg-checkbuilddeps` fails with `unmet build dependencies: build-essential:native`.

This builds a tiny empty package named `build-essential` with the same dependencies as the archive one, but with
`coreutils-from-gnu` instead of `coreutils-from-uutils`.

## Download

Get the `.deb` and `SHA256SUMS` from the [latest release](https://github.com/bleifrei/build-essentials/releases/latest)
(amd64, built for Ubuntu 26.04), then check the download in the folder you saved them to:

    sha256sum -c SHA256SUMS

To install it, follow [Install](#install), with `./build-essential_*.deb` instead of `./out/build-essential_*.deb`.
On another Ubuntu release or architecture, build it yourself as below.

## Build

    sudo apt install equivs
    ./build.sh
    # result: out/build-essential_<version>+gnu1_<arch>.deb

The dependency list and version are read from the archive's package, so the result follows Ubuntu's updates.
Rebuilding the same archive version? Use `REVISION=2 ./build.sh` so the new package is newer.

## Install

If the system already runs GNU coreutils (`dpkg -l coreutils-from-gnu` shows `ii`):

    # preview, it should only add the package itself
    apt -s install ./out/build-essential_*.deb
    sudo apt install ./out/build-essential_*.deb
    # keep apt upgrade from putting the archive package back
    sudo apt-mark hold build-essential

If the system still runs the Rust coreutils (the Ubuntu default), apt has to be told to switch. Essential packages
are involved, so apt asks for confirmation:

    sudo apt install --allow-remove-essential ./out/build-essential_*.deb coreutils-from-uutils-
    sudo apt-mark hold build-essential

(The `-` after `coreutils-from-uutils` means "remove it". Without it apt refuses with a conflict.)

When Ubuntu publishes a new build-essential, remove the hold (`apt-mark unhold build-essential`), build again,
install the new `.deb`, and hold again.

## License

Copyright (C) 2026 Jaka. Licensed under GPL-2.0-or-later, the same as the archive's `build-essential`.
See [LICENSE](LICENSE).
