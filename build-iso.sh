#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

if [[ $# -gt 1 ]]; then
    printf 'Usage: bash build-iso.sh [Lavender image reference]\n' >&2
    exit 2
fi
if [[ $(uname -m) != x86_64 ]]; then
    printf 'The Lavender installer requires an x86-64 build host.\n' >&2
    exit 1
fi

update_image=ghcr.io/vapenyk/lavender-bootc:45
payload=${1:-$update_image}
output="$PWD/out/lavender.iso"
builder=ghcr.io/osbuild/image-builder-cli@sha256:0faa3ffdb62052cb10a1a86bcb75ba65c2a9c2e7ec25e3e044c8a7773be2b3e5

mkdir -p out
if [[ -e $output || -L $output ]]; then
    printf 'Move the existing %s before building another ISO.\n' "$output" >&2
    exit 1
fi

sudo -v
if [[ $payload == localhost/lavender-bootc:45 ]]; then
    sudo podman build --layers --pull=always -t "$payload" .
else
    sudo podman pull -- "$payload"
fi

work=$(mktemp -d "$PWD/out/iso.XXXXXXXX")
installer="localhost/lavender-installer:${work##*.}"
cleanup() {
    sudo podman image rm "$installer" >/dev/null 2>&1 || true
    sudo rm -rf -- "$work"
}
trap cleanup EXIT
mkdir "$work/output"

# The installer reads the payload from USB and tracks the registry after installation.
printf 'bootc --source-imgref containers-storage:%s --target-imgref %s\n' \
    "$payload" "$update_image" > "$work/interactive-defaults.ks"

cat > "$work/iso.yaml" <<'YAML'
label: Lavender-Installer
grub2:
  timeout: 5
  entries:
    - name: Install Lavender
      linux: "/images/pxeboot/vmlinuz inst.stage2=hd:LABEL=Lavender-Installer console=tty0 inst.graphical rhgb quiet"
      initrd: "/images/pxeboot/initrd.img"
YAML

cat > "$work/Containerfile" <<'CONTAINERFILE'
FROM quay.io/fedora/fedora-bootc:45

RUN dnf5 -y install \
        anaconda anaconda-gui anaconda-install-img-deps anaconda-dracut \
        dracut-config-generic dracut-live dracut-network \
        grub2-efi-x64-cdboot grub2-pc-modules implantisomd5 \
        default-fonts-core-sans default-fonts-other-sans jq net-tools plymouth \
        squashfs-tools xorrisofs \
    && dnf5 clean all

COPY iso.yaml /usr/lib/image-builder/bootc/iso.yaml
COPY interactive-defaults.ks /usr/share/anaconda/interactive-defaults.ks

# Set up the temporary Anaconda boot environment.
RUN set -eux; \
    mkdir -p /boot/efi /var/mnt "$(realpath -m /root)" /etc/anaconda.repos.d; \
    cp -a /usr/lib/efi/*/*/EFI /boot/efi/; \
    printf '%s\n' 'install:x:0:0:root:/root:/usr/libexec/anaconda/run-anaconda' >> /etc/passwd; \
    printf '%s\n' 'install::14438:0:99999:7:::' >> /etc/shadow; \
    passwd -d root; \
    install -m 0755 /usr/share/anaconda/list-harddrives-stub /usr/bin/list-harddrives; \
    cp -a /usr/share/dnf5/repos.d/. /etc/anaconda.repos.d/; \
    systemctl set-default anaconda.target; \
    ln -sf /usr/lib/systemd/system/anaconda-shell@.service /etc/systemd/system/autovt@.service; \
    rm -f /usr/lib/systemd/system-generators/systemd-gpt-auto-generator; \
    mkdir -p /etc/systemd/logind.conf.d; \
    printf '[Login]\nReserveVT=2\n' > /etc/systemd/logind.conf.d/anaconda-shell.conf; \
    kernel=$(kernel-install list --json=short | jq -er '[.[] | select(.has_kernel == true) | .version] | if length == 1 then .[0] else error("Expected one installer kernel") end'); \
    DRACUT_NO_XATTR=1 dracut --force --zstd --reproducible --no-hostonly \
        --add 'anaconda dmsquash-live' "/usr/lib/modules/$kernel/initramfs.img" "$kernel"
CONTAINERFILE

sudo podman build --layers --pull=always -t "$installer" "$work"
storage=$(sudo podman info --format '{{.Store.GraphRoot}}')
sudo podman run --rm --privileged --security-opt label=disable \
    -v "$storage:/var/lib/containers/storage" \
    -v "$work/output:/output" \
    "$builder" build --output-dir /output --output-name install --bootc-ref "$installer" \
        --bootc-installer-payload-ref "$payload" --bootc-default-fs ext4 generic-iso

iso="$work/output/install.iso"
test -s "$iso"
sudo chown "$(id -u):$(id -g)" "$iso"
ln -- "$iso" "$output"
printf 'ISO: %s\n' "$output"
