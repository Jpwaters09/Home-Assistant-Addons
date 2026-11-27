#!/bin/sh
set -eu

cd /opt/partdb

mkdir -p /data/db /data/uploads /data/public_media /data/backups
chmod 0755 /data
chown -R www-data:www-data /data/db /data/uploads /data/public_media
chmod 0700 /data/backups

if [ ! -s /data/app_secret ]; then
    (umask 077; php -r 'echo bin2hex(random_bytes(32));' > /data/app_secret)
fi

chmod 0600 /data/app_secret
APP_SECRET="$(cat /data/app_secret)"
export APP_SECRET

export APP_ENV=docker
export DATABASE_URL='sqlite:////data/db/app.db'

export DB_AUTOMIGRATE=false
export COMPOSER_EXTRA_PACKAGES=''

if [ ! -f /data/db/app.db ]; then
    printf '1\n' > /data/db/enforce_foreign_keys
fi

if [ -f /data/db/enforce_foreign_keys ]; then
    export DATABASE_SQLITE_ENFORCE_FOREIGN_KEYS=1
fi

sudo -E -u www-data php bin/console cache:clear --no-warmup --no-interaction

if [ -s /data/db/app.db ]; then
    echo 'Backing up the database before startup migrations...'
    php -r '
        $target = "/data/backups/before-startup.sqlite.tmp";
        if (file_exists($target) && !unlink($target)) {
            throw new RuntimeException("Cannot remove old temporary backup");
        }
        $db = new PDO("sqlite:/data/db/app.db");
        $db->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);
        $db->exec("VACUUM INTO " . $db->quote($target));
        chmod($target, 0600);
        if (!rename($target, "/data/backups/before-startup.sqlite")) {
            throw new RuntimeException("Cannot save database backup");
        }
    '
fi

echo 'Applying Part-DB database migrations...'

sudo -E -u www-data php bin/console doctrine:migrations:migrate --no-interaction

echo 'Starting Part-DB...'
exec /usr/local/bin/partdb-entrypoint.sh "$@"