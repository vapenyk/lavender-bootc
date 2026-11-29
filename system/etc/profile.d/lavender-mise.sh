# Umbriel imports the login shell environment into the systemd user session.
case ":${PATH:-}:" in
    *":${MISE_DATA_DIR:-${XDG_DATA_HOME:-${HOME}/.local/share}/mise}/shims:"*) ;;
    *) . /usr/lib/environment.d/40-lavender-mise.conf ;;
esac
export PATH
