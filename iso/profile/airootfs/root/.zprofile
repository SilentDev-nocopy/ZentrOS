# Auto-run ZentrOS welcome on tty1
if [[ -z "${DISPLAY:-}" && "$(tty)" == "/dev/tty1" ]]; then
  /usr/local/bin/zentos-live-welcome
fi
