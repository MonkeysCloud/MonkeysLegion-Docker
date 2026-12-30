# MonkeysLegion Docker runtime

A PHP 8.4-FPM and nginx image for a MonkeysLegion app mounted at `/var/www/html`. This repository does not contain an application. For the full development stack with Redis and frontend tooling, use the [Skeleton's Docker setup](https://github.com/MonkeysCloud/MonkeysLegion-Skeleton/blob/main/docker/README.md).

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

`setup-monkeyslegion-app` runs Composer scripts and initializes the app environment. Run it only on a trusted project. It changes ownership of the mounted `var/` and `storage/` directories for PHP-FPM and adjusts the `.env` group so the workers can read it without making it public. Set `APP_PORT` to override port `8080`. Compose forwards the MySQL settings to PHP-FPM and stores the database in a named volume. Set `MYSQL_PASSWORD` and `MYSQL_ROOT_PASSWORD` consistently before initializing a new volume; changing them does not rotate credentials in an existing database.

```sh
docker compose ps
docker compose logs -f app db
docker compose down
```

`docker compose down` keeps the database. Only add `--volumes` if you intend to delete it. `/healthz` checks nginx; an HTTP 200 from `/` also checks app boot. Run `bash tests/smoke-compose.sh` to check both plus a MySQL query through PHP-FPM and clean shutdown on a disposable stack.

## Published images

The release workflow publishes to `ghcr.io/monkeyscloud/monkeyslegion`, targeting `linux/amd64` and `linux/arm64`. Inspect a release tag before using it:

```sh
TAG=v1.0.8 # replace with the release tag you want to verify
docker buildx imagetools inspect "ghcr.io/monkeyscloud/monkeyslegion:$TAG"
docker pull "ghcr.io/monkeyscloud/monkeyslegion:$TAG"
```

Use a tag or digest rather than `latest` for reproducible deployments. The quickstart builds from this checkout so it does not depend on a registry image containing the latest setup scripts.

## Production status

The Compose setup is for local development and has **not been tested in production**. Its credentials are local-only examples. Review TLS, secret management, file permissions, and backups before deploying. The smoke test does not verify hosted HTTPS or production mail delivery.

## License

The runtime configuration and scripts in this repository are licensed under the [MIT License](LICENSE). Third-party software in the image retains its own licenses.
