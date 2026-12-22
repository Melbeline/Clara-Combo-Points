#!/bin/bash
# Publie le zip d'un addon, prêt à extraire dans Interface\AddOns (les fichiers du dépôt à la racine du zip, le dossier
# de l'addon compris), sur la branche Telechargement de son dépôt : un seul commit, remplacé à chaque fois.
# Usage : bash tools/publish_zip.sh <worktree du dépôt> [branche publiée] [nom du zip]
#   Clara, édition sans (par défaut) :
#     bash tools/publish_zip.sh <worktree de Clara-Combo-Points-sans-ClassicUI>
#     https://github.com/Melbeline/Clara-Combo-Points/raw/Telechargement/Clara-Combo-Points-sans-ClassicUI.zip
#   ClassicFriendsList :
#     bash tools/publish_zip.sh <clone de ClassicFriendsList> main ClassicFriendsList.zip
#     https://github.com/Melbeline/ClassicFriendsList/raw/Telechargement/ClassicFriendsList.zip
set -e
SRC=${1:?worktree du depot}
BRANCH=${2:-Clara-Combo-Points-sans-ClassicUI}
NAME=${3:-Clara-Combo-Points-sans-ClassicUI.zip}
URL=$(git -C "$SRC" remote get-url origin)
git -C "$SRC" fetch -q origin "$BRANCH"
REV=$(git -C "$SRC" rev-parse --short FETCH_HEAD)
TMP=$(mktemp -d)
git -C "$SRC" archive --format=zip -o "$TMP/$NAME" FETCH_HEAD
cd "$TMP"
git init -q
git add "$NAME"
git -c user.name=Claude -c user.email=noreply@anthropic.com commit -qm "Download: $BRANCH at $REV, ready for Interface\\AddOns"
for i in 1 2 3 4; do git push -q -f "$URL" HEAD:Telechargement && break; sleep $((2**i)); done
cd / && rm -rf "$TMP"
echo "published $NAME ($BRANCH at $REV)"
