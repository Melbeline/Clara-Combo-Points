#!/bin/bash
# Publie le zip de l'édition sans ClassicUI, prêt à extraire dans Interface\AddOns (ses fichiers à la racine du zip,
# le dossier ClaraComboPoints compris), sur la branche Telechargement : un seul commit, remplacé à chaque fois.
# Lien fixe : https://github.com/Melbeline/Clara-Combo-Points/raw/Telechargement/Clara-Combo-Points-sans-ClassicUI.zip
# Usage : bash tools/publish_zip.sh <dossier de l'édition sans (worktree de Clara-Combo-Points-sans-ClassicUI)>
set -e
SRC=${1:?dossier de l edition sans}
NAME=Clara-Combo-Points-sans-ClassicUI.zip
URL=$(git -C "$SRC" remote get-url origin)
REV=$(git -C "$SRC" rev-parse --short origin/Clara-Combo-Points-sans-ClassicUI)
TMP=$(mktemp -d)
git -C "$SRC" archive --format=zip -o "$TMP/$NAME" origin/Clara-Combo-Points-sans-ClassicUI
cd "$TMP"
git init -q
git add "$NAME"
git -c user.name=Claude -c user.email=noreply@anthropic.com commit -qm "Download: the sans-ClassicUI edition at $REV, ready for Interface\\AddOns"
for i in 1 2 3 4; do git push -q -f "$URL" HEAD:Telechargement && break; sleep $((2**i)); done
cd / && rm -rf "$TMP"
echo "published $NAME ($REV)"
