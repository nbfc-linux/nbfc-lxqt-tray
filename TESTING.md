# Testing

## Distributions

Test on every distribution nbfc-linux ships packages for:

- Arch Linux
- Debian Bookworm
- Debian Trixie
- Ubuntu Jammy
- Ubuntu Noble
- Ubuntu Resolute
- Linux Mint 21
- Linux Mint 22
- Fedora 43
- Fedora 44
- Fedora 45
- openSUSE Tumbleweed
- Void Linux
- Alpine Linux

On each distribution:

- Install the package
- The plugin loads: the icon appears in the panel at the panel icon size.
- Clicking the icon opens the popup; a second click and a click outside close it.
- Dragging a fan slider makes the daemon receive `set-fan-speed` with the shown value; toggling Auto sends `"auto"`.
- Installed layout: `libnbfc.so` in the panel plugin dir (`libdir/lxqt-panel`), `nbfc.desktop` in `datadir/lxqt/lxqt-panel`, `tray.ico` in datadir.
- With no daemon running, the panel stays alive and the plugin degrades gracefully.

## Fake NBFC

If no "real" nbfc is installed (or the machine has no supported hardware),
use the fake client/server stack from the
[nbfc-lib](https://github.com/nbfc-linux/nbfc-lib) repository (`fake/`).
Its Makefile installs it into PATH under the real names:

    git clone https://github.com/nbfc-linux/nbfc-lib.git
    make -C nbfc-lib install-fake   # installs `nbfc` + `nbfc_service`; honors PREFIX/DESTDIR

Afterwards `nbfc start`, `nbfc status` and `nbfc set ...` work without
hardware or root, and this frontend finds them exactly like the real
package. Usage and deliberate deviations: docstring of `fake/nbfc.py`.
