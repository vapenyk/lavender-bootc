#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

# Keep the VM password and the disk it unlocks out of Git.
umask 077
mkdir -p out
if [[ -e out/lavender.qcow2 ]]; then
    printf 'Move the existing out/lavender.qcow2 before building another disk.\n' >&2
    exit 1
fi
work=$(mktemp -d "$PWD/out/build.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT

if [[ ! -f out/vm-password ]]; then
    openssl rand -hex 12 > "$work/password"
    mv -n -- "$work/password" out/vm-password
fi
password_hash=$(openssl passwd -6 -stdin < out/vm-password)
cat > "$work/config.toml" <<TOML
[[customizations.user]]
name = "lavender"
shell = "/usr/bin/zsh"
password = "$password_hash"
groups = ["wheel"]

[[customizations.disk.partitions]]
type = "plain"
fs_type = "ext4"
mountpoint = "/"
minsize = "20 GiB"
TOML

image=${1:-localhost/lavender-bootc:45}
if [[ $image == localhost/lavender-bootc:45 ]]; then
    sudo podman build --pull=always -t "$image" .
elif [[ -f /etc/ostree/auth.json ]]; then
    sudo podman pull --authfile /etc/ostree/auth.json -- "$image"
else
    sudo podman pull -- "$image"
fi
sudo podman run --rm --privileged --security-opt label=disable \
    -v /var/lib/containers/storage:/var/lib/containers/storage \
    -v "$work/config.toml:/config.toml:ro" \
    -v "$work:/output" \
    quay.io/centos-bootc/bootc-image-builder@sha256:851523884a476a8131415c07084bd73d8d7d9ed084e3d3faf210feda59b64332 \
    build --type qcow2 --rootfs ext4 --chown "$(id -u):$(id -g)" "$image"
chmod 600 "$work/qcow2/disk.qcow2"
ln -- "$work/qcow2/disk.qcow2" out/lavender.qcow2
printf 'Disk: %s\nPassword: %s\n' "$PWD/out/lavender.qcow2" "$PWD/out/vm-password"
