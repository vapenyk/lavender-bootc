FROM ghcr.io/ublue-os/base-main:45

RUN dnf5 -y install \
        accountsservice adwaita-cursor-theme bat bluez brightnessctl btop \
        fastfetch firefox flatpak git greetd gvfs gvfs-smb igt-gpu-tools imv \
        jq kitty libinput-utils micro mpv NetworkManager-wifi noctalia pavucontrol \
        pinentry-qt pipewire-alsa pipewire-pulseaudio podman polkit python3 \
        ripgrep rtkit udiskie upower wireplumber xdg-desktop-portal-gtk \
        xdg-terminal-exec xdg-user-dirs xorg-x11-server-Xwayland zsh \
    && dnf5 clean all

RUN dnf5 -y --repofrompath='terra,https://repos.fyralabs.com/terra45' \
        --setopt='terra.gpgkey=https://repos.fyralabs.com/terra45/key.asc' \
        --setopt=terra.gpgcheck=1 --setopt=terra.repo_gpgcheck=1 \
        --setopt='terra.includepkgs=umbriel-nightly,xdg-desktop-portal-umbriel-nightly,luciole-nightly,noctalia-greeter,starship' \
        install umbriel-nightly xdg-desktop-portal-umbriel-nightly luciole-nightly noctalia-greeter starship \
    && dnf5 clean all

COPY system/ /

RUN set -eux; \
    command -v start-umbriel noctalia luciole noctalia-greeter-session; \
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
    systemctl enable greetd.service bluetooth.service lavender-flatpak-preinstall.timer; \
    systemctl set-default graphical.target; \
    ostree container commit; \
    bootc container lint
