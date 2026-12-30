#!/bin/sh
# Prépare l'archive de l'addon Compagnon Forever avec le numéro de version (lu dans le .toc).
# Écrit addon/CompagnonForever-<version>.zip (à envoyer ou publier) et met à jour addon/CompagnonForever.zip.
# Le dossier dans l'archive reste « CompagnonForever » : le jeu exige que le dossier porte le nom du .toc.
set -e
cd "$(dirname "$0")/../addon"
V=$(sed -n 's/^## Version: *//p' CompagnonForever/CompagnonForever.toc | tr -d '\r')
[ -n "$V" ] || { echo "version introuvable dans le .toc"; exit 1; }
rm -f "CompagnonForever-$V.zip"
zip -qr "CompagnonForever-$V.zip" CompagnonForever -x '*.DS_Store'
cp "CompagnonForever-$V.zip" CompagnonForever.zip
echo "addon/CompagnonForever-$V.zip"
