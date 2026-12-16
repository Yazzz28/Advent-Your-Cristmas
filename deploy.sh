#!/usr/bin/env bash
# deploy.sh : déploiement en production (o2switch), identique dans tous les projets.
# À lancer sur le serveur, depuis n'importe où :  ~/<dossier-du-site>/deploy.sh
#
# Étapes : vérifications -> code (git pull) -> dépendances sans outils de dev
#          -> sauvegarde + migrations si besoin -> assets -> cache -> permissions -> test en ligne.
# S'arrête à la première erreur.
set -euo pipefail
umask 022
cd "$(dirname "$(readlink -f "$0")")"

# --- Réglages du projet (seule partie qui change d'un projet à l'autre) ----------
SITE_URL="https://adventyourcristmax.mennaa-yacine.fr"
CHECK_PATHS=(/)   # pages qui doivent répondre (200 ou redirection)
KIND="php"                 # symfony | php | static
ASSETS="none"             # none | asset-map | asset-map-sass | encore
# ---------------------------------------------------------------------------------

step() { printf '\n==> %s\n' "$*"; }
fail() { printf '\n✘ %s\n' "$*" >&2; exit 1; }
console() { APP_ENV=prod APP_DEBUG=0 php bin/console --no-interaction "$@"; }

step "Vérifications"
[ -z "$(git status --porcelain --untracked-files=no)" ] \
    || fail "Fichiers suivis modifiés sur le serveur (git status) : la prod doit être identique au dépôt."
case "$KIND" in
    symfony)
        php -r 'require "vendor/autoload.php"; (new Symfony\Component\Dotenv\Dotenv())->bootEnv(getcwd()."/.env");
            exit(($_SERVER["APP_ENV"] ?? "") === "prod" && !empty($_SERVER["APP_SECRET"]) ? 0 : 1);' \
            || fail "APP_ENV doit valoir prod et APP_SECRET être défini (dans .env.local)."
        ;;
    php)
        [ -f config/db.php ] || fail "config/db.php absent (identifiants de la base)."
        ;;
esac

step "Code"
git pull --ff-only
git log --oneline -1

if [ "$KIND" != static ]; then
    step "Dépendances PHP (sans outils de développement)"
    composer install --no-dev --optimize-autoloader --no-interaction --no-progress
fi

if [ "$KIND" = symfony ]; then
    step "Base de données"
    mkdir -p var/log
    if console doctrine:migrations:up-to-date >/dev/null 2>&1; then
        echo "Aucune migration en attente."
    else
        echo "Migrations en attente : sauvegarde des bases d'abord."
        "$HOME/bin/backup-dbs.sh" || fail "Sauvegarde impossible : migrations annulées."
        console doctrine:migrations:migrate --allow-no-migration
    fi
fi

case "$ASSETS" in
    asset-map|asset-map-sass)
        step "Assets (AssetMapper)"
        console importmap:install
        [ "$ASSETS" = asset-map-sass ] && console sass:build
        rm -rf public/assets
        console asset-map:compile
        ;;
    encore)
        step "Assets (Webpack Encore)"
        yarn install --frozen-lockfile --non-interactive
        yarn build
        ;;
esac

if [ "$KIND" = symfony ]; then
    step "Cache"
    console cache:clear
fi

step "Permissions du dossier public (lisible par le serveur web)"
PUBLIC_DIR=public
[ -d "$PUBLIC_DIR" ] || PUBLIC_DIR=.
find "$PUBLIC_DIR" -path ./.git -prune -o -type d -exec chmod 755 {} +
find "$PUBLIC_DIR" -path ./.git -prune -o -type f -exec chmod 644 {} +
[ -f deploy.sh ] && chmod 755 deploy.sh

step "Vérification en ligne"
errors=0
for path in "${CHECK_PATHS[@]}"; do
    code=$(curl -s -o /dev/null -m 20 -w '%{http_code}' "$SITE_URL$path")
    if [[ "$code" =~ ^(200|301|302|303)$ ]]; then echo "  OK  $code $path"; else echo "  KO  $code $path"; errors=$((errors + 1)); fi
done
for asset in $(curl -s -m 20 "$SITE_URL${CHECK_PATHS[0]}" \
        | grep -oE '(href|src)="/[^"#?]+\.(css|js)"' | sed -E 's/^(href|src)="//; s/"$//' | sort -u); do
    code=$(curl -s -o /dev/null -m 20 -w '%{http_code}' "$SITE_URL$asset")
    [ "$code" = 200 ] || { echo "  KO  $code $asset"; errors=$((errors + 1)); }
done
[ "$errors" -eq 0 ] || fail "$errors erreur(s) en ligne : voir ci-dessus."

printf '\n✔ Déploiement terminé : %s\n' "$SITE_URL"
