# Lavender bootc

Тестовый образ для двух Intel-ноутбуков на Universal Blue `base-main:45`. Внутри Umbriel, Noctalia, Noctalia Greeter, Luciole, Kitty и zsh. После загрузки система скачивает приложения из Flathub. Настройки из `~/nix/dotfiles` можно применить вручную после входа.

## Запуск в VM

Открой существующий диск `out/lavender.qcow2` в vm-curator или другом интерфейсе QEMU. Выбери UEFI, 4 ядра, 6 ГБ RAM, VirtIO для диска и графики, и User/SLIRP для сети. Для первого прогона используй UEFI без Secure Boot.

В greeter выбери **Umbriel**. Если диск собран локальным скриптом из этого репозитория, логин — `lavender`, пароль лежит в `out/vm-password`. После первого входа можешь выбрать zsh командой `sudo usermod -s /usr/bin/zsh "$USER"`. Затем выйди из сеанса и войди снова.

Для первичной проверки попробуй открыть Kitty через **Super+Enter**, запусти Luciole из терминала командой `luciole` и проверь панель Noctalia. Flatpak может скачивать рантаймы несколько минут.

## Собрать OCI

На Linux с Podman из корня репозитория:

```sh
podman build --pull=always -t localhost/lavender-bootc:45 .
```

Для VM на Fedora с rootful Podman запусти `bash build-vm.sh`. Скрипт соберёт OCI и преобразует его в QCOW2 через bootc-image-builder. На NixOS можно выполнить этот шаг внутри обычной Fedora VM. Требуется место для контейнеров и как минимум 20 ГиБ свободного места для сборки диска.

## Диагностика

Если графика не запустилась, переключись на **Ctrl+Alt+F3**, войди под той же учётной записью и проверь:

```sh
sudo journalctl -b -u greetd
journalctl --user -b -u umbriel -u noctalia
sudo journalctl -b -u lavender-flatpak-preinstall
sudo bootc status
```

Повторить установку Flatpak после восстановления сети можно через `sudo systemctl restart lavender-flatpak-preinstall.service`. Системные пакеты меняются в `Containerfile`, а приложения — в `system/usr/share/flatpak/preinstall.d/lavender.preinstall`.

Для локальных обновлений собирай OCI на самой Fedora-VM командой `sudo podman build --pull=always -t localhost/lavender-bootc:45 .`. После сборки используй `sudo bootc switch --transport containers-storage localhost/lavender-bootc:45` и перезагрузи VM. Предыдущий вариант ОС выбирается в меню загрузки или через `sudo bootc rollback` с последующей перезагрузкой.

Версии Umbriel и Luciole берутся из Terra nightly. Это тестовый образ для VM. Пакеты и настройки, специфичные для Vivobook, будут добавляться после проверки общей системы.
