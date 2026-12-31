# MonkeysLegion Docker runtime

A PHP 8.4-FPM and nginx image for a MonkeysLegion app mounted at `/var/www/html`. This repository does not contain an application. The local quickstart includes MySQL and Redis. For frontend tooling and the full development stack, use the [Skeleton's Docker setup](https://github.com/MonkeysCloud/MonkeysLegion-Skeleton/blob/main/docker/README.md).

## Local quickstart

Requires Docker with the Compose v2 plugin. From this repository, create a fresh Skeleton app (or set `APP_DIR` to an existing trusted local checkout):

```sh
mkdir -p app
docker compose build app
docker compose run --rm --no-deps --entrypoint composer -e COMPOSER_ALLOW_SUPERUSER=1 app \
  create-project --no-install --no-scripts --no-interaction --prefer-dist \
  monkeyscloud/monkeyslegion-skeleton . 2.5.6
docker compose run --rm --no-deps --entrypoint setup-monkeyslegion-app app
docker compose up -d --wait
curl -fsS http://127.0.0.1:8080/healthz
curl -fsS -o /dev/null -w '%{http_code}\n' http://127.0.0.1:8080/
```

`setup-monkeyslegion-app` runs Composer scripts and initializes the app environment. Run it only on a trusted project. It changes ownership of the mounted `var/` and `storage/` directories for PHP-FPM and adjusts the `.env` group so the workers can read it without making it public. Set `APP_PORT` to override port `8080`. Compose forwards the MySQL and Redis connection settings to PHP-FPM. MySQL uses a named volume; Redis is only reachable inside the Compose network and does not persist data. Set `MYSQL_PASSWORD` and `MYSQL_ROOT_PASSWORD` consistently before initializing a new volume; changing them does not rotate credentials in an existing database.

```sh
docker compose ps
docker compose logs -f app db redis
docker compose down
```

`docker compose down` keeps the database. Only add `--volumes` if you intend to delete it. `/healthz` checks nginx; an HTTP 200 from `/` also checks app boot. Run `bash tests/smoke-compose.sh` to boot Skeleton with `APP_ENV=production` and `APP_DEBUG=false` and check nginx health, the home page, MySQL and Redis through PHP-FPM, and a clean shutdown on a disposable stack.

## Published images

The release workflow publishes to `ghcr.io/monkeyscloud/monkeyslegion`, targeting `linux/amd64` and `linux/arm64`. Inspect a release tag before using it:

```sh
TAG=v1.0.9 # replace with the release tag you want to verify; see Redis requirements below
docker buildx imagetools inspect "ghcr.io/monkeyscloud/monkeyslegion:$TAG"
docker pull "ghcr.io/monkeyscloud/monkeyslegion:$TAG"
```

Use a tag or digest rather than `latest` for reproducible deployments. The quickstart builds from this checkout so it does not depend on a registry image containing the latest setup scripts.

## Production-mode hosting

MonkeysLegion's shared authentication state requires the PHP Redis extension (`ext-redis`) and a reachable Redis service outside `local` and `testing`. This checkout builds the extension into the runtime image. **The published `v1.0.9` image does not include it** and cannot boot Skeleton 2.5.6 in production mode without extending the image. Configure Redis via `REDIS_HOST`, `REDIS_PORT` (default `6379`), and `REDIS_PASSWORD` as needed; use a private, authenticated Redis service for production, not the disposable Compose service.

**Verified on Azure Container Apps (2026-12-31):** Skeleton 2.5.6 and the API 2.4.5, Live 2.7.2, and Inertia 2.5.4 starters booted in production mode on a temporary `linux/amd64` deployment using a `v1.0.9`-based image with `ext-redis` added and private Redis. All four passed health, first-request, valid HTTPS certificate, and HTTP-to-HTTPS redirect checks. Live and Inertia completed email verification through a private SMTP capture service; API passed a CLI-triggered queue-to-SMTP check.

This was hosted acceptance using disposable data, not a live production rollout. The test used SQLite and did not verify delivery to a real inbox, production backups, or multi-replica operation. The Compose quickstart's example credentials and infrastructure are for local use only.

## License

The runtime configuration and scripts in this repository are licensed under the [MIT License](LICENSE). Third-party software in the image retains its own licenses.
