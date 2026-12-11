#!/bin/bash
# Gribouille : charge le cadran dans le simulateur Connect IQ.
# Le simulateur doit deja etre ouvert. Ce script ne fait que :
#   monkeydo bin/Gribouille.prg fr265   (outil officiel du SDK Garmin)
cd "$(dirname "$0")"
SDK="$(cat "$HOME/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg")"
echo "SDK : $SDK"
"$SDK/bin/monkeydo" "bin/Gribouille.prg" fr265
echo
echo "Termine. Tu peux fermer cette fenetre."
