# Testing

## Distributions

Test on every distribution nbfc-linux publishes releases for:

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
- Arch Linux

On each distribution:

- Install the package
- The plugin loads: the icon appears in the panel at the panel icon size.
- Clicking the icon opens the popup; a second click and a click outside close it.
- Dragging a fan slider makes the daemon receive `set-fan-speed` with the shown value; toggling Auto sends `"auto"`.
- Installed layout: `libnbfc.so` in the panel plugin dir (`libdir/lxqt-panel`), `nbfc.desktop` in `datadir/lxqt/lxqt-panel`, `tray.ico` in datadir.
- With no daemon running, the panel stays alive and the plugin degrades gracefully.

## Fake daemon

A fake nbfc server for testing is available at http://github.com/nbfc-linux/nbfc-lib (`fake_nbfc_server.py`).
