# Lavender bootc

A Fedora 45 bootc image for two Intel laptops, based on Universal Blue's `base-main:45`. It ships Umbriel, Noctalia, Noctalia Greeter, Luciole, Kitty, and Zsh. The default Flathub apps download in the background after boot. Apply your dotfiles manually after signing in.

## Install or update from GHCR

The [GitHub Actions workflow](https://github.com/vapenyk/lavender-bootc/actions) builds the x86-64 image on pushes to `main` and publishes `ghcr.io/vapenyk/lavender-bootc:45`. You can also run it manually from the Actions tab.

Public GHCR packages can be pulled anonymously. If GHCR denies access, the package may still be private even though this repository is public. Create a [classic GitHub token with `read:packages`](https://github.com/settings/tokens/new?scopes=read:packages) using an account with access to the package. On the machine that will pull the image, run the following and paste the token at the password prompt. The credential stays on that machine.

```sh
sudo mkdir -p /etc/ostree
sudo podman login --authfile /etc/ostree/auth.json --username YOUR_GITHUB_USERNAME ghcr.io
sudo chmod 600 /etc/ostree/auth.json
```

From an existing Lavender VM or a Fedora Atomic installation, switch to the published image and reboot.

```sh
sudo bootc switch ghcr.io/vapenyk/lavender-bootc:45
sudo reboot
```

Use `sudo bootc status` after reboot to confirm the running image. For later releases on the same tag, use `sudo bootc upgrade` and reboot. To undo an OS update, select the previous deployment in the boot menu or run `sudo bootc rollback` and reboot.

## Install on a physical PC

1. Back up your files and boot the [Fedora 45 Sway Atomic installer](https://fedoraproject.org/atomic-desktops/) from USB in UEFI mode. For an initial test, use a spare drive and verify the installer's selected target before confirming partition changes. Use Secure Boot off for this first hardware test unless you have enrolled the Universal Blue signing key.
2. Install Fedora Atomic, create your primary user, and boot the installed system. The Homebrew setup expects the primary user to have UID and GID 1000, which you can check with `id`.
3. Connect to the internet, sign in to GHCR, and run the `bootc switch` steps above. After reboot, choose **Umbriel** in Noctalia Greeter and sign in with the account you created.
4. Check Wi-Fi, suspend, displays, and audio before relying on the installation. Use the previous deployment in the boot menu if you need to return to Fedora.

## Run in a VM

If `lavender-bootc` is already registered in VM Curator, select it in the list or use the launch command below.

```sh
vm-curator launch lavender-bootc
```

For a new VM, on a Fedora build machine run `bash build-vm.sh ghcr.io/vapenyk/lavender-bootc:45`. Import the resulting `out/lavender.qcow2` as an existing disk. If the package requires authentication, sign in both on the build machine and inside the new guest so it can fetch OS updates. Use UEFI with Secure Boot off, 4 CPU cores, 6 GB of RAM, VirtIO for the disk and graphics, and User/SLIRP networking.

Select **Umbriel** at the login screen. If you built the disk with this repository's script, sign in as `lavender` with the password in `out/vm-password`. On the desktop, **Super+Enter** opens Kitty. Run `luciole` to open the file manager. The first Flatpak download can take a few minutes.

## Development tools

The image includes an Arch `base-devel`-style toolchain with GCC, GNU Make, Autotools, pkg-config, patch, and the supporting utilities for building from source. Zed ships as an RPM and can be opened from the launcher or with `zed`. Rootless Podman, Starship, fzf, and mise are on the standard executable path.

Homebrew uses [Universal Blue's bootc integration](https://github.com/ublue-os/brew). On the first boot into this image, `brew-setup.service` extracts Homebrew to `/home/linuxbrew/.linuxbrew` for the primary account (UID and GID 1000). Open a new terminal after setup finishes. Fedora's shell startup loads the upstream Homebrew profile for interactive Bash and Zsh, with system executables first in `PATH`. Use `brew install`, `brew update`, and `brew upgrade` as that account, without `sudo`. The Homebrew prefix persists across OS updates.

The system adds [mise shims](https://mise.jdx.dev/dev-tools/shims.html) to the session PATH through `environment.d` and makes the same setting available to login shells. After installing a runtime with mise, its commands are available to terminals and desktop apps, including Zed. Starship prompt setup, fzf key bindings, and full mise shell hooks are optional and can be enabled in your own dotfiles.

## Build the image

Run this command from the repository root on a Linux system with Podman.

```sh
podman build --pull=always -t localhost/lavender-bootc:45 .
```

To build a bootable QCOW2, run `bash build-vm.sh` on Fedora with rootful Podman and OpenSSL. On NixOS, this step can run inside a separate Fedora VM. Allow at least 20 GiB of free space for disk creation, plus space for container images. The script writes `out/lavender.qcow2` and `out/vm-password`. To generate a fresh disk, first stop the VM and move the old QCOW2.

## Test a local build in an existing VM

To keep your files, installed apps, and account settings, run these commands inside the Fedora guest from the updated repository.

```sh
sudo podman build --pull=always -t localhost/lavender-bootc:45 .
sudo bootc switch --transport containers-storage localhost/lavender-bootc:45
sudo reboot
```

Once the VM tracks the local container store, run `sudo bootc upgrade` after subsequent builds and reboot to apply them. To return to published builds, repeat the GHCR switch above.

## Troubleshooting

If the graphical session fails, switch to **Ctrl+Alt+F3**, sign in, and check the service logs.

```sh
sudo journalctl -b -u greetd
journalctl --user -b -u umbriel -u noctalia
sudo journalctl -b -u lavender-flatpak-preinstall
sudo journalctl -b -u brew-setup
sudo bootc status
```

If the Flatpak download failed, restore network access and run `sudo systemctl restart lavender-flatpak-preinstall.service`. You can change system packages in [Containerfile](Containerfile) and the default app list in [lavender.preinstall](system/usr/share/flatpak/preinstall.d/lavender.preinstall).

Umbriel and Luciole use Terra nightly builds. The physical laptops and Vivobook-specific settings still need validation.
