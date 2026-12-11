#!/bin/bash
# Gribouille : ouvre le simulateur Connect IQ, y charge bin/Gribouille.prg
# (profil Forerunner 265), puis le recharge tout seul a chaque nouvelle
# compilation. Laisser cette fenetre ouverte pendant les tests ; la fermer
# pour arreter. Tout ce qui s'affiche est aussi copie dans _sdk/lanceur.log.
cd "$(dirname "$0")" || exit 1
mkdir -p _sdk
exec > >(tee "_sdk/lanceur.log") 2>&1

PRG="bin/Gribouille.prg"
DEVICE="fr265"

# 1. SDK actif (celui choisi dans le SDK Manager), sinon la copie locale _sdk/bin
CFG="$HOME/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg"
SDK=""
[ -f "$CFG" ] && SDK="$(cat "$CFG")"
SDK="${SDK%/}"
[ -x "$SDK/bin/monkeydo" ] || SDK="$PWD/_sdk"
echo "SDK : $SDK"

# 2. Java (monkeydo en a besoin) : Java portable du projet, sinon celui du Mac
if [ -x "_sdk/jre/Contents/Home/bin/java" ]; then
    export JAVA_HOME="$PWD/_sdk/jre/Contents/Home"
    export PATH="$JAVA_HOME/bin:$PATH"
elif ! /usr/libexec/java_home >/dev/null 2>&1; then
    echo
    echo "ERREUR : Java est introuvable sur ce Mac."
    echo "Il faut un Java (par exemple Temurin) pour charger le cadran dans le simulateur."
    exit 1
fi
java -version 2>&1 | head -1

if [ ! -f "$PRG" ]; then
    echo "ERREUR : $PRG n'existe pas encore (il faut d'abord compiler)."
    exit 1
fi

# 3. Simulateur : l'ouvrir s'il ne tourne pas deja
if ! pgrep -f "ConnectIQ.app/Contents/MacOS" >/dev/null; then
    echo "Ouverture du simulateur..."
    open -a "$SDK/bin/ConnectIQ.app"
    sleep 8
fi

# Date de modification du .prg (Linux puis macOS)
stamp() { stat -c %Y "$PRG" 2>/dev/null || stat -f %m "$PRG" 2>/dev/null; }

# Attendre que le .prg ne bouge plus pendant 2 s (compilation terminee)
settle() {
    local a b
    a="$(stamp)"; sleep 2; b="$(stamp)"
    while [ "$a" != "$b" ]; do a="$b"; sleep 2; b="$(stamp)"; done
}

stop_monkeydo() {
    pkill -TERM -P "$1" 2>/dev/null
    kill "$1" 2>/dev/null
    wait "$1" 2>/dev/null
}

echo
echo "Laisse cette fenetre ouverte : le cadran se recharge a chaque nouvelle compilation."
echo

# 4. Charger le cadran, puis le recharger quand le .prg change
while true; do
    LAST="$(stamp)"
    echo "$(date '+%H:%M:%S') Chargement de $PRG dans le simulateur ($DEVICE)..."
    "$SDK/bin/monkeydo" "$PRG" "$DEVICE" &
    PID=$!
    while kill -0 "$PID" 2>/dev/null && [ "$(stamp)" = "$LAST" ]; do sleep 2; done
    if [ "$(stamp)" != "$LAST" ]; then
        echo "$(date '+%H:%M:%S') Nouvelle compilation detectee : rechargement."
        stop_monkeydo "$PID"
        settle
        continue
    fi
    wait "$PID"; RC=$?
    echo "$(date '+%H:%M:%S') monkeydo s'est arrete (code $RC)."
    if [ "$RC" != "0" ]; then
        echo "Nouvel essai dans 5 s (simulateur pas encore pret ?)."
        sleep 5
    else
        echo "En attente d'une nouvelle compilation..."
        while [ "$(stamp)" = "$LAST" ]; do sleep 2; done
        settle
    fi
done
