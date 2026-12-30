#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

work=$(mktemp -d)
export APP_DIR="$work/app"
export APP_PORT=0
export COMPOSE_PROJECT_NAME="ml-docker-smoke-$(basename "$work" | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9')"
export MONKEYSLEGION_IMAGE="${COMPOSE_PROJECT_NAME}:local"
cleanup() {
    rc=$?
    trap - EXIT
    if (( rc != 0 )); then docker compose logs --no-color >&2 || true; fi
    if docker image inspect "$MONKEYSLEGION_IMAGE" >/dev/null 2>&1; then
        docker compose run --rm --no-deps --entrypoint sh app \
            -c 'chown -R "$1:$2" /var/www/html' sh "$(id -u)" "$(id -g)" >/dev/null 2>&1 || true
    fi
    docker compose down --volumes --remove-orphans --rmi local >/dev/null 2>&1 || true
    rm -rf "$work"
    exit "$rc"
}
trap cleanup EXIT

mkdir "$APP_DIR"
docker compose config --quiet
docker compose build app
docker compose run --rm --no-deps --entrypoint composer -e COMPOSER_ALLOW_SUPERUSER=1 app \
    create-project --no-install --no-scripts --no-interaction --prefer-dist \
    monkeyscloud/monkeyslegion-skeleton . 2.5.6
docker compose run --rm --no-deps --entrypoint setup-monkeyslegion-app app

docker compose up -d --wait --wait-timeout 180
url="http://$(docker compose port app 80)"
test "$(curl -fsS --max-time 10 "$url/healthz")" = OK
test "$(curl -sS --max-time 10 -o /dev/null -w '%{http_code}' "$url/")" = 200

# Check the same PHP-FPM worker environment and MySQL credentials used by the app.
docker compose exec -T app sh -c 'umask 022; cat > /var/www/html/public/compose-db-probe.php' <<'PHP'
<?php

declare(strict_types=1);

$db = new PDO(
    'mysql:host=' . getenv('DB_HOST') . ';port=' . getenv('DB_PORT') . ';dbname=' . getenv('DB_DATABASE'),
    getenv('DB_USERNAME'),
    getenv('DB_PASSWORD'),
);
echo $db->query('SELECT 1')->fetchColumn();
PHP
test "$(curl -fsS --max-time 10 "$url/compose-db-probe.php")" = 1
docker compose stop --timeout 10 app
test "$(docker inspect "$(docker compose ps -aq app)" --format '{{.State.ExitCode}}')" = 0
echo 'Compose smoke passed: nginx health, Skeleton HTTP 200, MySQL through PHP-FPM, clean stop.'
