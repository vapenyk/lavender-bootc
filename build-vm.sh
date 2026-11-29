#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

# Keep the VM password and the disk it unlocks out of Git.
umask 077
mkdir -p out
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
password = "$password_hash"
groups = ["wheel"]

[[customizations.filesystem]]
mountpoint = "/"
minsize = "20 GiB"
TOML

image=localhost/lavender-bootc:45
sudo podman build --pull=always -t "$image" .
sudo podman run --rm --privileged --security-opt label=disable \
    -v /var/lib/containers/storage:/var/lib/containers/storage \
    -v "$work/config.toml:/config.toml:ro" \
    -v "$work:/output" \
    quay.io/centos-bootc/bootc-image-builder:latest \
    --type qcow2 --rootfs ext4 --local "$image"
sudo chown -- "$(id -u):$(id -g)" "$work/qcow2/disk.qcow2"
chmod 600 "$work/qcow2/disk.qcow2"
mv -- "$work/qcow2/disk.qcow2" out/lavender.qcow2.new
mv -- out/lavender.qcow2.new out/lavender.qcow2
printf 'Disk: %s\nPassword: %s\n' "$PWD/out/lavender.qcow2" "$PWD/out/vm-password"
