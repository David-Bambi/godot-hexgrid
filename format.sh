#!/usr/bin/env bash
# Met en forme (gdformat) le code du module, des tests et des exemples.
# Les arguments sont passés à gdformat, ex. : ./format.sh --diff

cd "$(dirname "$0")" || exit 1

if ! command -v gdformat > /dev/null; then
	echo "gdformat introuvable : installer gdtoolkit (pipx install \"gdtoolkit==4.*\")"
	exit 1
fi

gdformat "$@" addons/hex_grid tests exemples
