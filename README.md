# nbfc-lxqt-tray

**nbfc-lxqt-tray** is a simple Qt-based LXQt Panel Plugin for [nbfc-linux](https://github.com/nbfc-linux/nbfc-linux).

It is written in C++.

Installation
------------

### Packages

| Operating System        | Download                       | Command                                                                            |
|-------------------------|--------------------------------|------------------------------------------------------------------------------------
| Arch Linux              | [1.0.0](https://github.com/nbfc-linux/nbfc-lxqt-tray/releases/download/1.0.0/arch-linux-nbfc-lxqt-tray-git-1.0.0-1-x86_64.pkg.tar.zst)       | `sudo pacman -U ./arch-linux-nbfc-lxqt-tray-git-1.0.0-1-x86_64.pkg.tar.zst`                                             |
| Debian Trixie           | [1.0.0](https://github.com/nbfc-linux/nbfc-lxqt-tray/releases/download/1.0.0/debian-trixie-nbfc-lxqt-tray_1.0.0_amd64.deb)   | `sudo apt install ./debian-trixie-nbfc-lxqt-tray_1.0.0_amd64.deb`                                       |
| Debian Bookworm         | [1.0.0](https://github.com/nbfc-linux/nbfc-lxqt-tray/releases/download/1.0.0/debian-bookworm-nbfc-lxqt-tray_1.0.0_amd64.deb) | `sudo apt install ./debian-bookworm-nbfc-lxqt-tray_1.0.0_amd64.deb`                                     |
| Ubuntu Resolute         | [1.0.0](https://github.com/nbfc-linux/nbfc-lxqt-tray/releases/download/1.0.0/ubuntu-resolute-nbfc-lxqt-tray_1.0.0_amd64.deb) | `sudo apt install ./ubuntu-resolute-nbfc-lxqt-tray_1.0.0_amd64.deb`                                     |
| Ubuntu Noble            | [1.0.0](https://github.com/nbfc-linux/nbfc-lxqt-tray/releases/download/1.0.0/ubuntu-noble-nbfc-lxqt-tray_1.0.0_amd64.deb)    | `sudo apt install ./ubuntu-noble-nbfc-lxqt-tray_1.0.0_amd64.deb`                                        |
| Ubuntu Jammy            | [1.0.0](https://github.com/nbfc-linux/nbfc-lxqt-tray/releases/download/1.0.0/ubuntu-jammy-nbfc-lxqt-tray_1.0.0_amd64.deb)    | `sudo apt install ./ubuntu-jammy-nbfc-lxqt-tray_1.0.0_amd64.deb`                                        |
| Linux Mint 22 (Wilma)   | [1.0.0](https://github.com/nbfc-linux/nbfc-lxqt-tray/releases/download/1.0.0/linux-mint-22-nbfc-lxqt-tray_1.0.0_amd64.deb)   | `sudo apt install ./linux-mint-22-nbfc-lxqt-tray_1.0.0_amd64.deb`                                       |
| Linux Mint 21 (Vanessa) | [1.0.0](https://github.com/nbfc-linux/nbfc-lxqt-tray/releases/download/1.0.0/linux-mint-21-nbfc-lxqt-tray_1.0.0_amd64.deb)   | `sudo apt install ./linux-mint-21-nbfc-lxqt-tray_1.0.0_amd64.deb`                                       |
| Fedora 45               | [1.0.0](https://github.com/nbfc-linux/nbfc-lxqt-tray/releases/download/1.0.0/fedora-45-nbfc-lxqt-tray-1.0.0-1.x86_64.rpm)       | `sudo dnf install ./fedora-45-nbfc-lxqt-tray-1.0.0-1.x86_64.rpm`                                           |
| Fedora 44               | [1.0.0](https://github.com/nbfc-linux/nbfc-lxqt-tray/releases/download/1.0.0/fedora-44-nbfc-lxqt-tray-1.0.0-1.x86_64.rpm)       | `sudo dnf install ./fedora-44-nbfc-lxqt-tray-1.0.0-1.x86_64.rpm`                                           |
| Fedora 43               | [1.0.0](https://github.com/nbfc-linux/nbfc-lxqt-tray/releases/download/1.0.0/fedora-43-nbfc-lxqt-tray-1.0.0-1.x86_64.rpm)       | `sudo dnf install ./fedora-43-nbfc-lxqt-tray-1.0.0-1.x86_64.rpm`                                           |
| OpenSuse (Tumbleweed)   | [1.0.0](https://github.com/nbfc-linux/nbfc-lxqt-tray/releases/download/1.0.0/opensuse-nbfc-lxqt-tray-1.0.0-1.x86_64.rpm)        | `sudo zypper install ./opensuse-nbfc-lxqt-tray-1.0.0-1.x86_64.rpm`                                         |
| Void Linux              | [1.0.0](https://github.com/nbfc-linux/nbfc-lxqt-tray/releases/download/1.0.0/void-nbfc-lxqt-tray-1.0.0_1.x86_64.xbps)            | `sudo xbps-rindex -a ./void-nbfc-lxqt-tray-1.0.0_1.x86_64.xbps && sudo xbps-install -y -R . void-nbfc-lxqt-tray-1.0.0_1.x86_64.xbps` |
| Alpine Linux            | [1.0.0](https://github.com/nbfc-linux/nbfc-lxqt-tray/releases/download/1.0.0/alpine-nbfc-lxqt-tray-1.0.0-r0.apk)          | `sudo apk add --allow-untrusted ./alpine-nbfc-lxqt-tray-1.0.0-r0.apk`                                |

### AUR

On Arch Linux, the project is also available in the [AUR](https://aur.archlinux.org/packages/nbfc-lxqt-tray) and is updated automatically with every release:

    yay -S nbfc-lxqt-tray

Usage
-----

After installing the plugin, the panel has to be restarted:

    lxqt-panel -q & lxqt-panel &

Add "NBFC" to the panel via the panel configuration ("Panel preferences" -> "Add plugins").
