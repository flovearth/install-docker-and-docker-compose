# Docker and Docker Compose Installer

This repository provides a Bash script that installs Docker Engine and Docker Compose from Docker's official Ubuntu apt repository. It also installs Docker Buildx.

## Where can I use this script?

Use the script on a 64-bit Ubuntu host with:

- Ubuntu Jammy 22.04 (LTS)
- Ubuntu Noble 24.04 (LTS)
- Ubuntu Resolute 26.04 (LTS)
- Ubuntu Stonking 26.10

Supported package architectures are `amd64`, `armhf`, `arm64`, `s390x`, and `ppc64el`.

This script is intended for Ubuntu virtual machines, bare-metal servers, cloud instances, and development workstations. It is not supported for macOS or Windows hosts. Linux Mint and other Ubuntu derivatives are not officially supported by Docker, so use this script on Ubuntu rather than as a cross-platform installer.

The script requires `sudo` or root privileges and a systemd-based Ubuntu installation.

## Security notice

Docker is not a sandbox for untrusted workloads. Docker members have root-equivalent access to the host through the Docker daemon.

The script does not add the current user to the `docker` group by default. To grant Docker access without `sudo`, use `--add-current-user` only for trusted administrator accounts.

Container port publishing can bypass host firewall rules. Review Docker's firewall documentation before exposing ports.

## Install

Clone the repository and run:

```bash
chmod +x install_docker_and_docker_compose.sh
sudo ./install_docker_and_docker_compose.sh
```

Running with `sudo` is supported, but the script can also invoke `sudo` itself:

```bash
./install_docker_and_docker_compose.sh
```

To grant the invoking user access to Docker:

```bash
sudo ./install_docker_and_docker_compose.sh --add-current-user
```

Then log out and back in, or start a shell with:

```bash
newgrp docker
```

Skip the verification container when installing on a host that should not pull an image:

```bash
sudo ./install_docker_and_docker_compose.sh --no-verify
```

## Verify the installation

```bash
docker --version
docker compose version
docker buildx version
```

If Docker was added to the current user's group, verify access with:

```bash
docker run --rm hello-world
```

Otherwise, run it with `sudo`.

## Options

```text
--add-current-user  Add the invoking user to the docker group
--no-verify         Skip the hello-world verification container
-h, --help          Show help
```
