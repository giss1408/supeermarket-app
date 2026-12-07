#!/usr/bin/env bash
# Puts the supermarket's two addresses into the shared Caddy, with the platform's domain instead of the local names:
#   deploy/api.caddy -> conf.d/supermarket.caddy      (the phone app's API; replaces the generic route of new-product.sh, which has no /media/*)
#   deploy/web.caddy -> conf.d/supermarket-web.caddy  (the app in a browser, its API, images and sign-in on one address)
# usage: install-web.sh [--print]      reads DOMAIN and SITE_SCHEME from platform/infra/.env (INFRA_ENV overrides the file)
# Run it again after any `new-product.sh supermarket`, which rewrites conf.d/supermarket.caddy.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; INFRA="$(cd "$HERE/../../platform/infra" && pwd)"
ENV_FILE="${INFRA_ENV:-$INFRA/.env}"
[ -f "$ENV_FILE" ] || { echo "$ENV_FILE not found: run make init in platform/infra first" >&2; exit 1; }
setting(){ sed -n "s/^$1=//p" "$ENV_FILE" | tail -1; }
DOMAIN="$(setting DOMAIN)"; SCHEME="$(setting SITE_SCHEME)"
[[ "$DOMAIN" =~ ^[a-z0-9.-]+$ ]] || { echo "DOMAIN is missing or not a host name in $ENV_FILE" >&2; exit 1; }

render(){ # file
  sed -e "s#http://supermarket-api\.localhost#${SCHEME}supermarket-api.${DOMAIN}#g" -e "s#http://supermarket\.localhost#${SCHEME}supermarket.${DOMAIN}#g" \
      -e "s#auth-api\.localhost#auth-api.${DOMAIN}#g" -e "s#supermarket-api\.localhost#supermarket-api.${DOMAIN}#g" "$HERE/$1"
}
if [ "${1:-}" = "--print" ]; then render api.caddy; render web.caddy; exit 0; fi

render api.caddy > "$INFRA/conf.d/supermarket.caddy"
render web.caddy > "$INFRA/conf.d/supermarket-web.caddy"
(cd "$INFRA" && docker compose exec -T caddy caddy reload --config /etc/caddy/Caddyfile)
echo "addresses installed: ${SCHEME:-https://}supermarket-api.${DOMAIN} and ${SCHEME:-https://}supermarket.${DOMAIN}"
