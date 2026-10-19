#!/usr/bin/env sh

# Kitty owns its palette through kitty.conf/darkman. OSC 10/11/4 would replace
# those configured colours at runtime for every command launched in a Kitty
# window, so only seed terminals that do not provide their own theme switcher.
if [ -z "${KITTY_WINDOW_ID:-}" ]; then
	cat ~/.local/state/caelestia/sequences.txt 2>/dev/null
fi

exec "$@"
