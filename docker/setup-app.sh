#!/bin/sh
set -eu
cd /var/www/html

if [ ! -f composer.json ] || [ ! -f bin/bootstrap-env.php ] || [ ! -f public/index.php ]; then
    echo 'Mount a MonkeysLegion Skeleton project at /var/www/html before setup.' >&2
    exit 1
fi

# Composer scripts can create .env; run only for a trusted local project.
COMPOSER_ALLOW_SUPERUSER=1 composer install --no-interaction --prefer-dist
php bin/bootstrap-env.php

mkdir -p var storage
chown -R www-data:www-data var storage
if [ -f .env ]; then
    chgrp www-data .env
    chmod 0640 .env
fi
