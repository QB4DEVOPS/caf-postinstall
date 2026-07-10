# CAF Dashboard

Static landing page for a CAF standalone lab. Served by `nginx:alpine` behind Traefik at the root hostname (`https://<CAF_HOSTNAME>/`).

Deployed automatically by `install.sh` when `ENABLE_DASHBOARD=1` in `caf.env`.

## Customize

Edit `index.html` service cards and header. Hostname/IP placeholders are replaced at deploy time from `caf.env`.

Traefik routing is defined in `docker-compose.yml` via Docker labels on the `proxy` network.
