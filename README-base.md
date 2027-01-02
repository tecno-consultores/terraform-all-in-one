# sinfallas/base-terraform

[![Docker Pulls base-terraform](https://img.shields.io/docker/pulls/sinfallas/base-terraform?style=flat&logo=docker&label=pulls&color=0db7ed)](https://hub.docker.com/r/sinfallas/base-terraform)
[![Multi-Arch base-terraform](https://img.shields.io/badge/arch-linux%2Famd64%20%7C%20linux%2Farm64-informational)](https://hub.docker.com/r/sinfallas/base-terraform)
[![Non-Root 10001](https://img.shields.io/badge/user-10001%3A10001%20non--root-brightgreen)](https://github.com/tecno-consultores/terraform-all-in-one/blob/main/Dockerfile-base)
[![QA-11X Rule Zero](https://img.shields.io/badge/QA--11X-Offline--Ready%20%7C%20Read--Only-0db7ed)](https://github.com/tecno-consultores/qa-11x)
[![License: MIT / BUSL-1.1](https://img.shields.io/badge/License-MIT%20%2F%20BUSL--1.1-blue.svg)](https://github.com/tecno-consultores/terraform-all-in-one/blob/main/LICENSE)

## Overview

`sinfallas/base-terraform` is a hardened, minimal, non-root (`10001:10001`), multi-architecture (`linux/amd64`, `linux/arm64`) **HashiCorp Terraform QA-11X Rule Zero** runner built on `debian:trixie-slim`.

It is designed for reproducible, air-gapped (`--network none --read-only --cap-drop=ALL`) IaC verification: `terraform fmt`, `terraform validate`, `terraform test` (offline mock providers), `tflint`, and OPA/Rego `conftest` policy enforcement.

> Need the full operational environment with SemaphoreUI, AWS CLI, Google Cloud CLI, and Ansible? Use [`sinfallas/terraform-all-in-one`](https://hub.docker.com/r/sinfallas/terraform-all-in-one).

## Supported Tags and Architectures

| Tag | Terraform Version | Base OS | Architectures |
| :--- | :--- | :--- | :--- |
| `latest`, `stable`, `1.17` | `1.17.3` | `debian:trixie-slim` | `linux/amd64`, `linux/arm64` |

## Preinstalled Toolchain (Commit-Pinned Go 1.27 Source Builds, 0 HIGH/CRITICAL CVEs)

* **Terraform `1.17.3` (`terraform`):** Built from official HashiCorp source (`BUSL-1.1`) pinned to commit `ae1d170d0a48b0b5f70666c43d6d190c9ca49b55` on Go 1.27 with CVE-patched dependencies (`linux/amd64` & `linux/arm64`).
* **TFLint `0.66.0` (`tflint`):** Built from official MPL-2.0 source pinned to commit `682cb3563394ecef93f0974fc19588ba3a1afcdb`.
* **Conftest `0.71.1` (`conftest`):** Built from official Apache-2.0 source pinned to commit `8f7ac015cb51d81992f2ffbe2b0c1451fd05d1c5`.
* **Minimal Runtime:** `bash`, `ca-certificates`, `git`, `jq`, `tzdata`.

## Environment Variables, Permissions, and HEALTHCHECK

| Setting | Default Value | Purpose |
| :--- | :--- | :--- |
| `USER` | `10001:10001` (`appuser`) | Non-root runtime compatible with `-u "$(id -u):$(id -g)"` |
| `WORKDIR` | `/workspace` | Mount point for your IaC repository |
| `HOME` | `/tmp` | Writable home directory under `--read-only` rootfs |
| `TF_IN_AUTOMATION` | `1` | Deterministic non-interactive CI output |
| `CHECKPOINT_DISABLE` | `1` | Disables HashiCorp Checkpoint update/telemetry checks |
| `TFLINT_PLUGIN_DIR` | `/tflint/plugins` | Mountable offline TFLint plugin cache |
| `HEALTHCHECK` | `terraform version && tflint --version && conftest --version` | Interval `30s`, timeout `10s`, retries `3` |

## Quickstart (Air-Gapped Read-Only QA)

```bash
docker run --rm --restart=no --network none --read-only \
  --cap-drop=ALL --security-opt=no-new-privileges:true \
  --tmpfs /tmp:rw,noexec,nosuid,nodev \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e TF_PLUGIN_CACHE_DIR=/terraform/plugin-cache \
  -v "$(pwd):/workspace" \
  -v "${HOME}/.cache/qa-11x-terraform:/terraform/plugin-cache" \
  -w /workspace \
  sinfallas/base-terraform:latest \
  bash -euo pipefail -c "
    terraform fmt -check -recursive
    terraform init -backend=false -input=false
    terraform validate
    terraform test
    tflint --recursive
    conftest test --policy policy .
  "
```

## Build & Local Certification

```bash
./build-base.sh --check
./build-base.sh --local
./build-base.sh --arm64-check
```

## Source Code, Author, and License

* **GitHub Repository:** [tecno-consultores/terraform-all-in-one](https://github.com/tecno-consultores/terraform-all-in-one)
* **License:** [MIT License (`MIT`)](https://github.com/tecno-consultores/terraform-all-in-one/blob/main/LICENSE) (Dockerfile/scripts/examples; OCI image label `MIT AND BUSL-1.1`) — Copyright (C) 2026 Jesus Palencia (Creado en Tecno Consultores)
* **Third-Party Image Software & `BUSL-1.1` Notice:** Bundled `tflint` (`MPL-2.0`) and `conftest` (`Apache-2.0`) retain their open-source licenses. **HashiCorp Terraform (`BUSL-1.1`) Notice:** The bundled Terraform binary (with its HashiCorp license preserved at `/usr/share/licenses/terraform/LICENSE`) is governed by the Business Source License 1.1 (`BUSL-1.1`), which permits internal/production use but prohibits offering it to third parties as a paid competitive offering (e.g., managed/hosted SaaS competing with HCP Terraform). For a 100% OSI open-source alternative without `BUSL-1.1` restrictions, use [`sinfallas/base-opentofu`](https://hub.docker.com/r/sinfallas/base-opentofu) (`MPL-2.0`).
