#!/usr/bin/env bash
# Vérifie la mise en forme (gdlint, gdformat --check) du module, des tests et des exemples,
# puis lance les tests GUT.
# Les deux étapes tournent toujours ; le script échoue si l'une échoue.
# Les arguments sont passés à GUT, ex. : ./run_test.sh -gunit_test_name=distance

cd "$(dirname "$0")" || exit 1

lint_status=0
if command -v gdlint > /dev/null; then
	echo "=== gdlint"
	gdlint addons/hex_grid tests exemples || lint_status=1
	echo "=== gdformat --check"
	gdformat --check addons/hex_grid tests exemples || lint_status=1
else
	echo "gdlint introuvable : installer gdtoolkit (pipx install \"gdtoolkit==4.*\")"
	lint_status=1
fi

echo "=== Tests GUT"
# L'import enregistre les class_name (HexCoords) avant de lancer les tests.
godot --headless --path . --import > /dev/null 2>&1
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit "$@"
test_status=$?

[ "$lint_status" -eq 0 ] && [ "$test_status" -eq 0 ]
