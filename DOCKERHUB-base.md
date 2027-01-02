# sinfallas/base-terraform

[![Docker Pulls](https://img.shields.io/docker/pulls/sinfallas/base-terraform?style=flat&logo=docker&color=0db7ed)](https://hub.docker.com/r/sinfallas/base-terraform)
[![Multi-Arch](https://img.shields.io/badge/Arch-linux%2Famd64%20%7C%20linux%2Farm64-informational)](https://hub.docker.com/r/sinfallas/base-terraform)
[![Non-Root](https://img.shields.io/badge/User-10001%3A10001%20non--root-brightgreen)](https://hub.docker.com/r/sinfallas/base-terraform)
[![License: MIT / BUSL-1.1](https://img.shields.io/badge/License-MIT%20%2F%20BUSL--1.1-blue.svg)](https://github.com/tecno-consultores/terraform-all-in-one/blob/main/LICENSE)
[![Docs](https://img.shields.io/badge/Docs-EN%20%7C%20ES-0db7ed)](https://docs-11x.tecnoconsultores.net/qa-11x/docker-images/)

A minimal, non-root, multi-architecture **Terraform IaC verification** container image (`debian:trixie-slim`) preloaded with **`terraform`**, **`tflint`**, and OPA/Rego **`conftest`** — built from commit-pinned Go 1.27 sources with zero cloud credentials, zero background daemons, and zero host installs.

**Works 100% standalone** in any Terraform repository or CI/CD pipeline (`fmt`, `validate`, `test`, `tflint`, `conftest`). It is also used as an official IaC verification image by the [QA-11X](https://docs-11x.tecnoconsultores.net/qa-11x/) ecosystem, though **no QA-11X setup is required**.

> Need the full operational environment with SemaphoreUI, AWS CLI, Google Cloud CLI, and Ansible? Use [`sinfallas/terraform-all-in-one`](https://hub.docker.com/r/sinfallas/terraform-all-in-one).
> Prefer MPL-2.0 OpenTofu? Use [`sinfallas/base-opentofu`](https://hub.docker.com/r/sinfallas/base-opentofu).

---

## Quick Start (Standalone Usage)

### 1. Format, validate, lint, and test your Terraform repository

```bash
docker run --rm \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -v "$(pwd):/workspace" \
  -w /workspace \
  sinfallas/base-terraform:latest \
  bash -euo pipefail -c "terraform fmt -check -recursive && terraform init -backend=false -input=false && terraform validate && tflint --recursive"
```

### 2. Optional: Air-gapped offline validation + OPA/Rego policy checks (`--network none`)

```bash
docker run --rm --restart=no --network none --read-only \
  --cap-drop=ALL --security-opt=no-new-privileges:true \
  --tmpfs /tmp:rw,noexec,nosuid,nodev \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e TF_PLUGIN_CACHE_DIR=/terraform/plugin-cache \
  -v "$(pwd):/workspace" \
  -v "${HOME}/.cache/terraform-plugins:/terraform/plugin-cache:ro" \
  -w /workspace \
  sinfallas/base-terraform:latest \
  bash -euo pipefail -c "terraform fmt -check -recursive && terraform validate && terraform test && conftest test --policy policy ."
```

---

## Supported Tags & Architectures

| Tag | Terraform / Base OS | Architectures | Channel |
| :--- | :--- | :--- | :--- |
| `latest`, `stable`, `1.17` | Terraform `1.17.3` (`debian:trixie-slim`) | `linux/amd64`, `linux/arm64` | Current default |

---

## What's Included

- **IaC & Policy Binaries (Go 1.27 source builds):** `terraform` `1.17.3` (`BUSL-1.1`), `tflint` `0.66.0` (`MPL-2.0`), `conftest` `0.71.1` (`Apache-2.0`).
- **Minimal Runtime:** `bash`, `ca-certificates`, `git`, `jq`, `tzdata`.
- **Container Defaults:** `USER 10001:10001` (`appuser`), `WORKDIR /workspace`, `HOME=/tmp`, `TF_IN_AUTOMATION=1`, `CHECKPOINT_DISABLE=1`, `TFLINT_PLUGIN_DIR=/tflint/plugins`, `CMD ["/bin/bash"]`.

---

## Documentation, Source & Support

- **Full Standalone Guide & CI/CD Recipes:** [English](https://docs-11x.tecnoconsultores.net/qa-11x/docker-images/) · [Español](https://docs-11x.tecnoconsultores.net/es/qa-11x/docker-images/)
- **Docker Troubleshooting (UID/GID, caches & read-only tips):** [docs-11x.tecnoconsultores.net/qa-11x/docker-troubleshooting/](https://docs-11x.tecnoconsultores.net/qa-11x/docker-troubleshooting/)
- **Source Code & `Dockerfile-base`:** [github.com/tecno-consultores/terraform-all-in-one](https://github.com/tecno-consultores/terraform-all-in-one)
- **Governance & Security Policies:** [GOVERNANCE.md](https://github.com/tecno-consultores/terraform-all-in-one/blob/main/GOVERNANCE.md) · [CONTRIBUTING.md](https://github.com/tecno-consultores/terraform-all-in-one/blob/main/CONTRIBUTING.md) · [SECURITY.md](https://github.com/tecno-consultores/terraform-all-in-one/blob/main/SECURITY.md)
- **License:** [MIT](https://github.com/tecno-consultores/terraform-all-in-one/blob/main/LICENSE) (`MIT AND BUSL-1.1`) — Copyright (C) 2026 Jesus Palencia (Tecno Consultores). Bundled `tflint` (`MPL-2.0`) and `conftest` (`Apache-2.0`) are open source. **Terraform `BUSL-1.1` Notice:** Bundled Terraform CLI (license at `/usr/share/licenses/terraform/LICENSE`) prohibits paid competitive/SaaS offerings under HashiCorp's Additional Use Grant; for 100% OSI open-source IaC, use [`sinfallas/base-opentofu`](https://hub.docker.com/r/sinfallas/base-opentofu) (`MPL-2.0`).
