# nginx/Dockerfile
FROM nginx:1.27-alpine

RUN apk add --no-cache certbot certbot-nginx bash busybox-suid

ENV SERVER_NAME=example.com
ENV CERT_EMAIL=admin@example.com
ENV UPSTREAM_HTTP=http://host.docker.internal:8000
ENV UPSTREAM_WS=http://host.docker.internal:9000

RUN mkdir -p /var/www/html /var/cache/nginx /var/log/nginx /etc/nginx/sites-enabled

COPY conf/nginx.conf /etc/nginx/nginx.conf
COPY sites-templates /etc/nginx/sites-templates
COPY docker/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# cron for renewals (deploy-hook reloads nginx)
RUN echo '0 3,15 * * * certbot renew --quiet --deploy-hook "nginx -s reload"' > /etc/crontabs/root

VOLUME ["/etc/letsencrypt", "/var/www/html", "/var/log/nginx", "/var/cache/nginx"]
EXPOSE 80 443

CMD ["/entrypoint.sh"]
