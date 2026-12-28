#!/usr/bin/env bash

set -Eeuo pipefail
umask 022

readonly DOCKER_KEY_URL="https://download.docker.com/linux/ubuntu/gpg"
readonly DOCKER_KEY_PATH="/etc/apt/keyrings/docker.asc"
readonly DOCKER_SOURCE_PATH="/etc/apt/sources.list.d/docker.sources"

add_current_user=false
verify_install=true

usage() {
  cat <<'EOF'
Usage: sudo ./install_docker_and_docker_compose.sh [options]

Install Docker Engine and Docker Compose plugin on a supported Ubuntu release.

Options:
  --add-current-user  Add the invoking user to the docker group (root-equivalent)
  --no-verify         Skip the hello-world verification container
  -h, --help          Show this help
EOF
}

die() {
  printf 'Error: %s\n' "$*" >&2
  exit 1
}

run_privileged() {
  if [[ ${EUID} -eq 0 ]]; then
    "$@"
  else
    sudo -A "$@"
  fi
}

apt_get() {
  run_privileged env DEBIAN_FRONTEND=noninteractive apt-get "$@"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --add-current-user)
      add_current_user=true
      shift
      ;;
    --no-verify)
      verify_install=false
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      die "Unknown option: $1"
      ;;
  esac
done

if [[ ${EUID} -ne 0 ]] && ! command -v sudo >/dev/null 2>&1; then
  die "This script requires sudo or root privileges."
fi

[[ -r /etc/os-release ]] || die "Cannot read /etc/os-release."
# shellcheck disable=SC1091
. /etc/os-release

[[ ${ID:-} == "ubuntu" ]] || die "This script supports Ubuntu only."

case "${VERSION_CODENAME:-}" in
  jammy|noble|resolute|stonking)
    ;;
  *)
    die "Unsupported Ubuntu release: ${PRETTY_NAME:-unknown}. Supported codename: jammy, noble, resolute, or stonking."
    ;;
esac

case "$(dpkg --print-architecture)" in
  amd64|armhf|arm64|s390x|ppc64el)
    ;;
  *)
    die "Unsupported package architecture: $(dpkg --print-architecture)"
    ;;
esac

for command_name in apt-get curl gpg dpkg systemctl; do
  command -v "${command_name}" >/dev/null 2>&1 ||
    die "Required command not found: ${command_name}"
done

invoking_user=${SUDO_USER:-${USER:-}}
if [[ ${add_current_user} == true ]]; then
  [[ -n ${invoking_user} && ${invoking_user} != "root" ]] ||
    die "--add-current-user requires a non-root invoking user."
  id "${invoking_user}" >/dev/null 2>&1 ||
    die "Invoking user does not exist: ${invoking_user}"
fi

printf 'Installing Docker Engine and Docker Compose on %s...\n' "${PRETTY_NAME:-Ubuntu}"

# Remove packages that can conflict with Docker's official packages.
apt_get remove -y \
  docker.io docker-compose docker-compose-v2 docker-doc docker-buildx podman-docker \
  containerd runc

apt_get update
apt_get install -y --no-install-recommends ca-certificates curl gnupg

tmp_key=$(mktemp)
tmp_source=$(mktemp)
trap 'rm -f "${tmp_key:-}" "${tmp_source:-}"' EXIT

curl --fail --location --silent --show-error --proto '=https' --tlsv1.2 \
  --retry 3 --retry-delay 1 "${DOCKER_KEY_URL}" -o "${tmp_key}"
gpg --batch --yes --dearmor -o "${tmp_key}.asc" "${tmp_key}"

run_privileged install -d -m 0755 /etc/apt/keyrings
run_privileged install -m 0644 "${tmp_key}.asc" "${DOCKER_KEY_PATH}"
rm -f "${tmp_key}.asc"

cat >"${tmp_source}" <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: ${VERSION_CODENAME}
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: ${DOCKER_KEY_PATH}
EOF

run_privileged install -m 0644 "${tmp_source}" "${DOCKER_SOURCE_PATH}"

apt_get update
apt_get install -y --no-install-recommends \
  docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

run_privileged systemctl enable --now docker

if [[ ${add_current_user} == true ]]; then
  printf 'Adding %s to the docker group; this grants root-equivalent daemon access.\n' "${invoking_user}"
  run_privileged usermod -aG docker "${invoking_user}"
fi

if [[ ${verify_install} == true ]]; then
  run_privileged docker run --rm hello-world
fi

printf '\nDocker: '
docker --version
printf 'Compose: '
docker compose version

if [[ ${add_current_user} == true ]]; then
  printf '\nLog out and back in, or run: newgrp docker\n'
else
  printf '\nDocker commands require sudo unless you rerun with --add-current-user.\n'
fi
