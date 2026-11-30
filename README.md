# Lavender bootc

A Fedora 45 bootc image for x86-64 PCs, based on Universal Blue's `base-main:45`. It ships Umbriel, Noctalia, Noctalia Greeter, Luciole, Kitty, and Zsh. The default Flathub apps download in the background after boot. Umbriel and Noctalia have system defaults under `/etc/xdg`. Apply your own dotfiles manually after signing in to give them precedence.

## Install or update from GHCR

The [GitHub Actions workflow](https://github.com/vapenyk/lavender-bootc/actions) builds the x86-64 image on pushes to `main` and publishes `ghcr.io/vapenyk/lavender-bootc:45`. You can also run it manually from the Actions tab.

Every published build also has its own `45-<run-id>-<attempt>` tag. Find the exact tag in the workflow's publish log and use it with `bootc switch` to boot that build.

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

Use `sudo bootc status` after reboot to confirm the running image. The bootc timer downloads and stages OS updates in the background for the next reboot. Run `sudo bootc upgrade` to check and stage an update immediately. To undo an OS update, select the previous deployment in the boot menu or run `sudo bootc rollback` and reboot.

## Install on a physical PC

### Build and use the Lavender installer ISO

On an x86-64 Linux host with `sudo` and Podman, run the command below. The script downloads the published image, builds an Anaconda installer around it, and writes `out/lavender.iso`. Allow several tens of GiB for container layers and temporary files. Move an existing ISO before rebuilding.

```sh
bash build-iso.sh
```

To embed a local build of this checkout instead, run `bash build-iso.sh localhost/lavender-bootc:45`.

Write the ISO to a USB drive and boot it in UEFI mode. In Anaconda, select the target disk and create your account. The ISO carries the OS image for offline installation. After installation, Lavender tracks `ghcr.io/vapenyk/lavender-bootc:45` for updates and downloads the default Flatpak apps when networking is available. [Image Builder ISO documentation](https://osbuild.org/docs/developer-guide/projects/image-builder/advanced/bootc/isos/)

### Switch from an existing Fedora Atomic installation

1. Back up your files and boot the [Fedora 45 Sway Atomic installer](https://fedoraproject.org/atomic-desktops/) from USB in UEFI mode. For an initial test, use a spare drive and verify the installer's selected target before confirming partition changes. Use Secure Boot off for this first hardware test unless you have enrolled the Universal Blue signing key.
2. Install Fedora Atomic, create your primary user, and boot the installed system. The Homebrew setup expects the primary user to have UID and GID 1000, which you can check with `id`.
3. Connect to the internet and run the `bootc switch` steps above. After reboot, choose **Umbriel** in Noctalia Greeter and sign in with the account you created.
4. Fedora detects hardware on boot and loads the appropriate drivers and firmware available in the image. Check Wi-Fi, suspend, displays, and audio on your PC. Use the previous deployment in the boot menu if you need to return to Fedora.

## Run in a VM

If `lavender-bootc` is already registered in VM Curator, select it in the list or use the launch command below.

```sh
vm-curator launch lavender-bootc
```

For a new VM, on a Fedora build machine run `bash build-vm.sh ghcr.io/vapenyk/lavender-bootc:45`. Import the resulting `out/lavender.qcow2` as an existing disk. If the package requires authentication, sign in both on the build machine and inside the new guest so it can fetch OS updates. Use UEFI with Secure Boot off, 4 CPU cores, 6 GB of RAM, VirtIO for the disk and graphics, and User/SLIRP networking.

Select **Umbriel** at the login screen. If you built the disk with this repository's script, sign in as `lavender` with the password in `out/vm-password`. On the desktop, **Super+Enter** opens Kitty. Run `luciole` to open the file manager. The first Flatpak download can take a few minutes.

## Development tools

The image includes an Arch `base-devel`-style toolchain with GCC, GNU Make, Autotools, pkg-config, patch, and the supporting utilities for building from source. Zed ships as an RPM and can be opened from the launcher or with `zed`. Starship, fzf, and mise are on the standard executable path. The image also includes `libfuse.so.2` for older AppImages and `libcrypt.so.1` for binaries that depend on it.

Homebrew uses [Universal Blue's bootc integration](https://github.com/ublue-os/brew) from `ghcr.io/ublue-os/brew:latest`. On the first boot into this image, `brew-setup.service` extracts Homebrew to `/home/linuxbrew/.linuxbrew` for the primary account (UID and GID 1000). Open a new terminal after setup finishes. Fedora's shell startup loads the upstream Homebrew profile for interactive Bash and Zsh, with system executables first in `PATH`. Use `brew install`, `brew update`, and `brew upgrade` as that account, without `sudo`. The Homebrew prefix persists across OS updates.

The system adds [mise shims](https://mise.jdx.dev/dev-tools/shims.html) to the session PATH through `environment.d` and makes the same setting available to login shells. After installing a runtime with mise, its commands are available to terminals and desktop apps, including Zed. Interactive Zsh loads Starship, fzf key bindings (including Ctrl+R), and mise shell hooks from `/etc/zshrc.d/`. Personal Zsh settings load afterward from `~/.zshrc`. If your dotfiles already initialize fzf or Starship, you can remove those duplicate lines from your personal configuration.

Iosevka Nerd Font, JetBrainsMono Nerd Font, and FiraCode Nerd Font are installed system-wide.

Kitty starts Zsh by default, and newly created accounts use Zsh as their login shell. To switch an existing account created under Fedora to Zsh for all logins, run the following as that account and sign out and back in.

```sh
sudo usermod --shell /usr/bin/zsh "$(id -un)"
```

## Virtual machines and containers

Run `vm-curator` as your normal user to manage QEMU VMs. The image includes graphical QEMU, UEFI firmware, swtpm, passt, and a SPICE viewer. Enable CPU virtualization in your PC's firmware if `/dev/kvm` is missing. [VM Curator documentation](https://github.com/mroboff/vm-curator/tree/v1.5.0#dependencies)

Run `podman` as your normal user and `sudo docker` for Docker. Docker starts when its system socket receives a connection. Use `sudo docker compose` for Compose. Access to the Docker socket grants root-equivalent privileges. [Docker daemon access](https://docs.docker.com/engine/install/linux-postinstall/#manage-docker-as-a-non-root-user)

## Build the image

Run this command from the repository root on a Linux system with Podman.

```sh
podman build --pull=always -t localhost/lavender-bootc:45 .
```

To build a bootable QCOW2, run `bash build-vm.sh` on Fedora with rootful Podman and OpenSSL. On NixOS, this step can run inside a separate Fedora VM. Allow at least 20 GiB of free space for disk creation, plus space for container images. The script writes `out/lavender.qcow2` and `out/vm-password`. To generate a fresh disk, first stop the VM and move the old QCOW2.

## Deploy a local build on an existing Lavender installation

On the installed system, open a terminal in the updated repository. These commands stage the local build for the next boot and preserve your account and home directory.

```sh
sudo podman build --layers --pull=always -t localhost/lavender-bootc:45 .
sudo bootc switch --transport containers-storage localhost/lavender-bootc:45
sudo reboot
```

Once the system tracks the local container store, run `sudo bootc upgrade` after subsequent builds and reboot to apply them. To return to published builds, repeat the GHCR switch above. [bootc local build documentation](https://bootc.dev/bootc/booting-local-builds.html)

Flatpak synchronizes apps installed from the default list after boot. Vesktop and Telegram are available for manual installation from Flathub (`dev.vencord.Vesktop` and `org.telegram.desktop`). [Flatpak preinstall documentation](https://docs.flatpak.org/en/latest/flatpak-command-reference.html#flatpak-preinstall)

## Troubleshooting

If the graphical session fails, switch to **Ctrl+Alt+F3**, sign in, and check the service logs.

```sh
sudo journalctl -b -u greetd
journalctl --user -b -u umbriel -u noctalia
sudo journalctl -b -u lavender-flatpak-preinstall
sudo journalctl -b -u brew-setup
sudo journalctl -b -u bootc-fetch-apply-updates.service
sudo bootc status
```

Flatpak preinstallation retries twice at 30-second intervals after a failure. If it exhausts its attempts, restore network access and run these commands.

```sh
sudo systemctl reset-failed lavender-flatpak-preinstall.service
sudo systemctl restart lavender-flatpak-preinstall.service
```

You can change system packages in [Containerfile](Containerfile) and the default app list in [lavender.preinstall](system/usr/share/flatpak/preinstall.d/lavender.preinstall).

Umbriel and Luciole use Terra nightly builds.
