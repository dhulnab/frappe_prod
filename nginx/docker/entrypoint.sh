# nginx/docker/entrypoint.sh
#!/usr/bin/env sh
set -eu

# defaults if not provided
: "${SERVER_NAME:?SERVER_NAME is required}"
: "${CERT_EMAIL:?CERT_EMAIL is required}"
: "${UPSTREAM_HTTP:?UPSTREAM_HTTP is required}"
: "${UPSTREAM_WS:?UPSTREAM_WS is required}"

mkdir -p /etc/nginx/sites-enabled

# Always render HTTP-only vhost first so ACME can pass immediately
envsubst '$SERVER_NAME $UPSTREAM_HTTP $UPSTREAM_WS' \
  < /etc/nginx/sites-templates/dev-site-http.conf \
  > /etc/nginx/sites-enabled/dev-site.conf

# Background job: try to get cert if missing, then enable HTTPS and reload
(
  # small delay to ensure nginx is listening on :80
  sleep 2

  if [ ! -f "/etc/letsencrypt/live/${SERVER_NAME}/fullchain.pem" ]; then
    # Use webroot so future renewals also use webroot (no port conflicts)
    certbot certonly --webroot -w /var/www/html \
      -d "${SERVER_NAME}" \
      --email "${CERT_EMAIL}" --agree-tos --no-eff-email \
      ${STAGING:+--staging} || true
  fi

  # If cert exists, render SSL vhost and reload
# AFTER (overwrite bootstrap; keep only one file)
  if [ -f "/etc/letsencrypt/live/${SERVER_NAME}/fullchain.pem" ]; then
    envsubst '$SERVER_NAME $UPSTREAM_HTTP $UPSTREAM_WS' \
      < /etc/nginx/sites-templates/dev-site-ssl.conf \
      > /etc/nginx/sites-enabled/dev-site.conf
    # remove any leftover bootstrap/extra files just in case
    rm -f /etc/nginx/sites-enabled/dev-site-ssl.conf /etc/nginx/sites-enabled/dev-site-http.conf 2>/dev/null || true
    nginx -s reload || true
  fi
) &

# Start cron for renewals
# (certbot remembers the webroot method and will reload nginx on success)
echo '0 3,15 * * * certbot renew --quiet --deploy-hook "nginx -s reload"' > /etc/crontabs/root
crond -b || true

# Finally start nginx in foreground
exec nginx -g 'daemon off;'
