FROM ghcr.io/ublue-os/brew@sha256:9c51c948d48de69b0fadfb3d97dc1a7eaa91a4e5a2af7b2b6626fdd8fca362b1 AS brew
FROM ghcr.io/ublue-os/base-main:45

RUN dnf5 -y install \
        accountsservice adwaita-cursor-theme bat bluez brightnessctl btop \
        fastfetch firefox flatpak fzf git greetd gvfs gvfs-smb igt-gpu-tools imv \
        jq kitty libinput-utils micro mpv NetworkManager-wifi noctalia pavucontrol \
        pinentry-qt pipewire-alsa pipewire-pulseaudio podman polkit python3 \
        ripgrep rtkit udiskie upower wireplumber xdg-desktop-portal-gtk \
        xdg-terminal-exec xdg-user-dirs xorg-x11-server-Xwayland zsh \
    && dnf5 clean all

RUN dnf5 -y --repofrompath='terra,https://repos.fyralabs.com/terra45' \
        --setopt='terra.gpgkey=https://repos.fyralabs.com/terra45/key.asc' \
        --setopt=terra.gpgcheck=1 --setopt=terra.repo_gpgcheck=1 \
        --setopt='terra.includepkgs=umbriel-nightly,xdg-desktop-portal-umbriel-nightly,luciole-nightly,noctalia-greeter,mise,starship,zed,zed-cli,zed-cli-compat-zfs' \
        install umbriel-nightly xdg-desktop-portal-umbriel-nightly luciole-nightly noctalia-greeter mise starship zed \
    && dnf5 clean all

# Build tools for source packages, equivalent to Arch's base-devel.
RUN dnf5 -y install \
        autoconf automake binutils bison debugedit diffutils fakeroot file \
        findutils flex gawk gcc gcc-c++ gettext glibc-devel grep groff gzip \
        libtool m4 make patch pkgconf-pkg-config sed texinfo which \
    && dnf5 clean all

COPY --from=brew /system_files/ /
COPY system/ /

RUN set -eux; \
    type start-umbriel noctalia luciole noctalia-greeter-session; \
    type gcc g++ make pkg-config zed podman fzf starship mise; \
    test -s /usr/share/homebrew.tar.zst; \
    getent passwd greetd; \
    grep -Eq "^d /var/lib/noctalia-greeter 0750 greetd greetd " /usr/lib/tmpfiles.d/noctalia-greeter.conf; \
    test -f /usr/share/wayland-sessions/umbriel.desktop; \
    test -f /usr/lib/systemd/user/umbriel-session.target; \
    sed 's/^#\s*\(WantedBy=umbriel-session.target\)$/\1/' \
        /usr/share/noctalia/assets/noctalia.service > /usr/lib/systemd/user/noctalia.service; \
    grep -Fx 'WantedBy=umbriel-session.target' /usr/lib/systemd/user/noctalia.service; \
    systemctl --global enable noctalia.service; \
    systemctl disable getty@tty1.service; \
    systemctl disable rpm-ostreed-automatic.timer; \
    systemctl enable greetd.service bluetooth.service brew-setup.service lavender-flatpak-preinstall.timer; \
    systemctl set-default graphical.target; \
    ostree container commit; \
    bootc container lint
