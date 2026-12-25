FROM jbtronics/part-db1:2.22.4

USER root

RUN mkdir -p /opt/partdb \
    && cp -a /var/www/html/. /opt/partdb/ \
    && rm -rf /opt/partdb/uploads /opt/partdb/public/media /opt/partdb/var/cache \
    && ln -s /data/uploads /opt/partdb/uploads \
    && ln -s /data/public_media /opt/partdb/public/media \
    && sed -i 's|/var/www/html|/opt/partdb|g' /etc/apache2/sites-available/symfony.conf

WORKDIR /opt/partdb

RUN printf '%s\n' \
    '<Directory /opt/partdb/public>' \
    '    Options -Indexes +FollowSymLinks' \
    '    AllowOverride All' \
    '    Require all granted' \
    '</Directory>' \
    > /etc/apache2/conf-available/ha-partdb.conf \
    && a2enconf ha-partdb

COPY run.sh /usr/local/bin/ha-partdb-run.sh
RUN sed -i 's/\r$//' /usr/local/bin/ha-partdb-run.sh \
    && chmod 0755 /usr/local/bin/ha-partdb-run.sh

ENV APP_ENV=docker

ENTRYPOINT ["/usr/local/bin/ha-partdb-run.sh"]
CMD ["/usr/local/bin/apache2-foreground"]
