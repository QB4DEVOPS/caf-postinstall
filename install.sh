#!/bin/bash
# CAF v1.31.0 post-install — run on the Ubuntu VM as root after caf install.
# Idempotent: safe to re-run.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [[ -f "${SCRIPT_DIR}/caf.env" ]]; then
  # shellcheck source=/dev/null
  source "${SCRIPT_DIR}/caf.env"
fi

: "${CAF_HOSTNAME:?Set CAF_HOSTNAME in caf.env}"
: "${CAF_IP:?Set CAF_IP in caf.env}"
ENABLE_IPV6_NDP="${ENABLE_IPV6_NDP:-1}"
ENABLE_IPV6_NETPLAN="${ENABLE_IPV6_NETPLAN:-0}"
ENABLE_DASHBOARD="${ENABLE_DASHBOARD:-1}"
ENABLE_RUNNER_PATCH="${ENABLE_RUNNER_PATCH:-1}"

CERT_DIR="/opt/caf/traefik/etc/certs"
CERT_CRT="${CERT_DIR}/${CAF_HOSTNAME}.crt"
CERT_KEY="${CERT_DIR}/${CAF_HOSTNAME}.key"
DYNAMIC_YML="/opt/caf/traefik/etc/dynamic.yml"

log() { echo "==> $*"; }

require_root() {
  if [[ $EUID -ne 0 ]]; then
    echo "Run as root: sudo bash $0" >&2
    exit 1
  fi
}

compose_file() {
  local svc="$1"
  for path in \
    "/opt/caf/${svc}/docker/docker-compose.yml" \
    "/opt/caf/${svc}/docker-compose.yml"; do
    if [[ -f "$path" ]]; then
      echo "$path"
      return 0
    fi
  done
  return 1
}

compose_up() {
  local svc="$1"
  local file
  if file="$(compose_file "$svc")"; then
    log "Starting ${svc} (${file})"
    docker compose -f "$file" up -d
  else
    echo "WARN: no compose file for ${svc}" >&2
  fi
}

step_certs() {
  log "TLS certificates"
  mkdir -p "${CERT_DIR}" /root/.minio/certs
  if [[ ! -f "${CERT_CRT}" ]]; then
    openssl req -x509 -newkey rsa:4096 -sha256 -days 3650 -nodes \
      -keyout "${CERT_KEY}" -out "${CERT_CRT}" \
      -subj "/CN=${CAF_HOSTNAME}" \
      -addext "subjectAltName=DNS:${CAF_HOSTNAME},DNS:*.${CAF_HOSTNAME},IP:${CAF_IP}"
  else
    echo "  certs already exist"
  fi
  cp -f "${CERT_CRT}" /root/.minio/certs/public.crt
  cp -f "${CERT_KEY}" /root/.minio/certs/private.key
}

step_traefik_binary() {
  log "Traefik binary"
  if [[ -x /usr/local/bin/traefik ]]; then
    echo "  already installed"
    return
  fi
  local bin
  bin="$(find /var/lib/docker/overlay2 -name traefik -type f 2>/dev/null | head -1 || true)"
  if [[ -z "$bin" ]]; then
    echo "ERROR: traefik binary not found in docker overlay — pull a CAF image first" >&2
    exit 1
  fi
  cp "$bin" /usr/local/bin/traefik
  chmod +x /usr/local/bin/traefik
}

step_traefik_config() {
  log "Traefik config"
  mkdir -p /opt/caf/traefik/etc
  cp "${SCRIPT_DIR}/templates/traefik.yml" /opt/caf/traefik/etc/traefik.yml
  cat > "${DYNAMIC_YML}" <<EOF
tls:
  certificates:
    - certFile: ${CERT_CRT}
      keyFile:  ${CERT_KEY}
  stores:
    default:
      defaultCertificate:
        certFile: ${CERT_CRT}
        keyFile:  ${CERT_KEY}

http:
  serversTransports:
    insecure:
      insecureSkipVerify: true
EOF
  cp "${SCRIPT_DIR}/templates/traefik.service" /etc/systemd/system/traefik.service
  systemctl daemon-reload
  systemctl enable traefik
  systemctl restart traefik
}

step_proxy_network() {
  log "Docker proxy network"
  docker network inspect proxy >/dev/null 2>&1 || docker network create proxy
}

step_hosts() {
  log "VM /etc/hosts entries"
  local names=(
    "${CAF_HOSTNAME}"
    "gitlab.${CAF_HOSTNAME}"
    "minio.${CAF_HOSTNAME}"
    "vscode.${CAF_HOSTNAME}"
    "radkit.${CAF_HOSTNAME}"
    "netascode.${CAF_HOSTNAME}"
    "platdocs.${CAF_HOSTNAME}"
  )
  for name in "${names[@]}"; do
    if ! grep -qE "[[:space:]]${name}([[:space:]]|$)" /etc/hosts; then
      echo "${CAF_IP}  ${name}" >> /etc/hosts
      echo "  added ${name}"
    fi
  done
}

step_start_services() {
  log "Start CAF containers"
  for svc in gitlab gitlab-runner vscode radkit-service radkit minio netascode platdocs; do
    compose_up "$svc" || true
  done
}

step_netascode() {
  log "Netascode stripprefix fix"
  local dest="/opt/caf/netascode/docker/docker-compose.yml"
  local src="${SCRIPT_DIR}/overlays/netascode-docker-compose.yml"
  if [[ ! -f "$dest" ]]; then
    echo "  skipped — ${dest} missing"
    return
  fi
  cp "$dest" "${dest}.bak.postinstall"
  sed "s/\${CAF_HOSTNAME}/${CAF_HOSTNAME}/g" "$src" > "$dest"
  docker rm -f netascode 2>/dev/null || true
  docker compose -p netascode -f "$dest" up -d
}

step_tls_backends() {
  log "MinIO / RADKit Traefik TLS backend patch"
  python3 "${SCRIPT_DIR}/scripts/patch-tls-backends.py"
  for svc in minio radkit-service radkit; do
    local file
    if file="$(compose_file "$svc")"; then
      docker compose -f "$file" up -d
    fi
  done
}

step_platdocs() {
  log "Platdocs restart policy"
  python3 "${SCRIPT_DIR}/scripts/patch-platdocs.py"
  local file
  if file="$(compose_file platdocs")"; then
    docker compose -f "$file" up -d --force-recreate
  fi
}

step_radkit_password() {
  if [[ -z "${RADKIT_PASSWORD:-}" ]]; then
    echo "  skipped (set RADKIT_PASSWORD in caf.env to apply)"
    return
  fi
  log "RADKit password"
  local pwfile="/opt/caf/radkit-service/secrets/radkit_superadmin_password.txt"
  if [[ ! -f "$pwfile" ]]; then
    echo "  skipped — ${pwfile} missing"
    return
  fi
  printf '%s' "${RADKIT_PASSWORD}" > "$pwfile"
  docker rm -f radkit 2>/dev/null || true
  local file=""
  file="$(compose_file radkit-service)" || file="$(compose_file radkit)" || true
  if [[ -n "$file" ]]; then
    docker compose -f "$file" up -d
  fi
}

step_runner() {
  if [[ "${ENABLE_RUNNER_PATCH}" != "1" ]]; then
    echo "  skipped (ENABLE_RUNNER_PATCH=0)"
    return
  fi
  log "GitLab runner config patch"
  export CAF_HOSTNAME CAF_IP
  python3 "${SCRIPT_DIR}/scripts/patch-runner-config.py"
  docker restart gitlab-runner-2 2>/dev/null || docker restart gitlab-runner 2>/dev/null || true
}

step_ipv6_netplan() {
  if [[ "${ENABLE_IPV6_NETPLAN}" != "1" ]]; then
    echo "  skipped (ENABLE_IPV6_NETPLAN=0)"
    return
  fi
  log "IPv6 netplan (dual-stack)"
  export IPV6_ADDRESS="${IPV6_ADDRESS:-}"
  export IPV6_GATEWAY="${IPV6_GATEWAY:-}"
  export IPV6_INTERFACE="${IPV6_INTERFACE:-ens192}"
  python3 "${SCRIPT_DIR}/scripts/configure-ipv6-netplan.py"
}

step_ipv6_ndp() {
  if [[ "${ENABLE_IPV6_NDP}" != "1" ]]; then
    echo "  skipped (ENABLE_IPV6_NDP=0)"
    return
  fi
  log "IPv6 NDP firewall fix"
  bash "${SCRIPT_DIR}/scripts/fix-ipv6-ndp.sh"
}

step_dashboard() {
  if [[ "${ENABLE_DASHBOARD}" != "1" ]]; then
    echo "  skipped (ENABLE_DASHBOARD=0)"
    return
  fi
  local dash_src="${SCRIPT_DIR}/dashboard"
  if [[ ! -f "${dash_src}/index.html" ]] && [[ -f "${SCRIPT_DIR}/../dashboard/index.html" ]]; then
    dash_src="${SCRIPT_DIR}/../dashboard"
  fi
  if [[ ! -f "${dash_src}/index.html" ]]; then
    echo "  skipped — dashboard/ not found next to caf-postinstall"
    return
  fi
  log "Dashboard landing page"
  mkdir -p /opt/caf/dashboard
  cp "${dash_src}/index.html" /opt/caf/dashboard/index.html
  cp "${dash_src}/docker-compose.yml" /opt/caf/dashboard/docker-compose.yml
  sed -i "s/caf-st-01.test.lab/${CAF_HOSTNAME}/g" /opt/caf/dashboard/docker-compose.yml
  sed -i "s/caf-st-01.test.lab/${CAF_HOSTNAME}/g" /opt/caf/dashboard/index.html
  sed -i "s/192.168.1.54/${CAF_IP}/g" /opt/caf/dashboard/index.html
  chmod 644 /opt/caf/dashboard/index.html
  docker compose -f /opt/caf/dashboard/docker-compose.yml up -d
}

step_verify() {
  log "Health check"
  systemctl is-active traefik
  docker ps --format 'table {{.Names}}\t{{.Status}}' | head -15
  echo ""
  for url in \
    "https://${CAF_HOSTNAME}" \
    "https://gitlab.${CAF_HOSTNAME}" \
    "https://minio.${CAF_HOSTNAME}" \
    "https://netascode.${CAF_HOSTNAME}/netascode/" \
    "https://platdocs.${CAF_HOSTNAME}/platdocs/"; do
    code="$(curl -sk -o /dev/null -w '%{http_code}' "$url" || echo err)"
    echo "  ${url} -> ${code}"
  done
  echo ""
  echo "GitLab root password: caf gitlab password"
  echo "Runner: register manually in GitLab UI if not done (see README)"
}

main() {
  require_root
  step_certs
  step_traefik_binary
  step_traefik_config
  step_proxy_network
  step_hosts
  step_start_services
  step_netascode
  step_tls_backends
  step_platdocs
  step_radkit_password
  step_runner
  step_ipv6_netplan
  step_ipv6_ndp
  step_dashboard
  step_verify
  log "Done"
}

main "$@"
