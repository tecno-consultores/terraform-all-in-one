# sinfallas/terraform-all-in-one

[![Docker Pulls](https://img.shields.io/docker/pulls/sinfallas/terraform-all-in-one?style=flat&logo=docker&color=blue)](https://hub.docker.com/r/sinfallas/terraform-all-in-one)
[![Multi-Arch](https://img.shields.io/badge/Arch-linux%2Famd64%20%7C%20linux%2Farm64-informational)](https://hub.docker.com/r/sinfallas/terraform-all-in-one)
[![License: MIT / BUSL-1.1](https://img.shields.io/badge/License-MIT%20%2F%20BUSL--1.1-blue.svg)](https://github.com/tecno-consultores/terraform-all-in-one/blob/main/LICENSE)
[![Docs](https://img.shields.io/badge/Docs-EN%20%7C%20ES-0db7ed)](https://docs-11x.tecnoconsultores.net/qa-11x/docker-images/)

An all-in-one Ubuntu `26.04` DevOps & Infrastructure-as-Code container combining **Terraform**, **AWS CLI v2**, **Google Cloud CLI**, **Ansible**, a pre-cached Terraform AWS provider, and the **SemaphoreUI** web interface (port `3000`) — ready to run either as a persistent **SemaphoreUI automation server** or as an on-demand **CLI toolbox**.

**Works 100% standalone** via `docker run` or Docker Compose.

> Looking for a minimal, non-root (`10001:10001`), air-gapped Terraform QA runner (`terraform`, `tflint`, `conftest`, zero daemons)? Use [`sinfallas/base-terraform`](https://hub.docker.com/r/sinfallas/base-terraform).
> Prefer OpenTofu instead of Terraform? Use [`sinfallas/opentofu-all-in-one`](https://hub.docker.com/r/sinfallas/opentofu-all-in-one).

---

## Quick Start (Standalone Usage)

### 1. Run with SemaphoreUI web interface (`http://127.0.0.1:3000`)

```yaml
# docker-compose.yml
services:
  terraform:
    image: sinfallas/terraform-all-in-one:latest
    restart: unless-stopped
    ports:
      - "127.0.0.1:3000:3000"
    environment:
      AWS_ACCESS_KEY_ID: ${AWS_ACCESS_KEY_ID:-}
      AWS_SECRET_ACCESS_KEY: ${AWS_SECRET_ACCESS_KEY:-}
      AWS_DEFAULT_REGION: ${AWS_DEFAULT_REGION:-us-east-1}
    volumes:
      - ./semaphore_data:/app
      - ./recursos:/recursos
```

```bash
docker compose up -d
```

Open `http://127.0.0.1:3000` (see the [GitHub README](https://github.com/tecno-consultores/terraform-all-in-one) for initial admin bootstrap credentials and change the password immediately on first login).

### 2. Use as a one-off CLI toolbox (without starting SemaphoreUI)

Override the entrypoint to run `terraform`, `aws`, `gcloud`, or `ansible` directly against your local directory:

```bash
docker run --rm -it \
  --entrypoint /bin/bash \
  -v "$(pwd):/recursos" \
  -w /recursos \
  sinfallas/terraform-all-in-one:latest
```

---

## Supported Tags & Architectures

| Tag | Base OS | Architectures | Notes |
| :--- | :--- | :--- | :--- |
| `latest` | Ubuntu `26.04` LTS | `linux/amd64`, `linux/arm64` | Terraform + AWS/GCP CLI + Ansible + SemaphoreUI |

---

## What's Included

- **IaC, Cloud & Automation:** `terraform` (with pre-cached AWS provider in `/usr/local/share/terraform/plugins`), `awscli` v2 (+ `configuraraws` helper script), `google-cloud-cli`, `ansible`, `semaphoreui` (port `3000`).
- **Networking & System Utilities:** `ssh`, `sshpass`, `sshfs`, `rsync`, `git`, `jq`, `curl`, `wget`, `gnupg`, `s3fs`, `swaks`, `expect`, `python3-pip`, `tar`, `zip`, `unzip`, `nano`.
- **Recommended Volumes:** `/app` (SemaphoreUI persistent state) and `/recursos` (playbooks, Terraform code, SSH keys, helper scripts).

---

## Documentation, Source & Support

- **Full Standalone Guide & Image Comparison:** [English](https://docs-11x.tecnoconsultores.net/qa-11x/docker-images/) · [Español](https://docs-11x.tecnoconsultores.net/es/qa-11x/docker-images/)
- **Source Code, `docker-compose.yml` & Issues:** [github.com/tecno-consultores/terraform-all-in-one](https://github.com/tecno-consultores/terraform-all-in-one)
- **Governance & Security Policies:** [GOVERNANCE.md](https://github.com/tecno-consultores/terraform-all-in-one/blob/main/GOVERNANCE.md) · [CONTRIBUTING.md](https://github.com/tecno-consultores/terraform-all-in-one/blob/main/CONTRIBUTING.md) · [SECURITY.md](https://github.com/tecno-consultores/terraform-all-in-one/blob/main/SECURITY.md)
- **License:** [MIT](https://github.com/tecno-consultores/terraform-all-in-one/blob/main/LICENSE) (`MIT AND BUSL-1.1`) — Copyright (C) 2026 Jesus Palencia (Tecno Consultores). Bundled tools (`SemaphoreUI` MIT, `awscli`/`google-cloud-cli` Apache-2.0, `Ansible` GPL-3.0+, `hashicorp/aws` MPL-2.0) retain their upstream licenses. **Terraform `BUSL-1.1` Warning:** Internal use is allowed, but offering SemaphoreUI + Terraform to third parties as a paid competitive/hosted service violates HashiCorp `BUSL-1.1`. Prefer [`sinfallas/opentofu-all-in-one`](https://hub.docker.com/r/sinfallas/opentofu-all-in-one) (`MPL-2.0`) for unrestricted OSI licensing.
