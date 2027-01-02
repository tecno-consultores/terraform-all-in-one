# Technical Governance — `sinfallas/base-terraform` / `sinfallas/terraform-all-in-one`

This document defines the engineering, lifecycle, licensing, security, multi-architecture, and release governance rules for `tecno-consultores/terraform-all-in-one` (`sinfallas/base-terraform` / `sinfallas/terraform-all-in-one`), part of the **QA-11X** / `dockerqa` base image fleet maintained by **Tecno Consultores (`tecno-consultores`)**.

---

## 1. Maintainer & Release Authority

* **Lead Maintainer:** Jesus Palencia (`<sinfallas@gmail.com>`, GitHub `@sinfallas`).
* **Organization:** Tecno Consultores (`tecno-consultores`).
* **Publishing Gate (`QA-GIT-GATE-01`):** Automated agents may author, build, validate locally (`--check`, `--validate-only`, `--local`), and create local commits, but **MUST NEVER** execute Docker Hub pushes, `git push`, or release tagging without explicit operator authorization.

---

## 2. Image Tracks & Multi-Architecture Policy

| Tag / Image | Base OS / Toolchain | Architectures | Channel / Notes |
| :--- | :--- | :--- | :--- |
| `sinfallas/base-terraform:latest`, `:1.17` | `debian:trixie-slim` + Terraform `1.17.3` | `linux/amd64`, `linux/arm64` | Minimal Non-Root QA (`USER 10001:10001`, `MIT AND BUSL-1.1`) |
| `sinfallas/terraform-all-in-one:latest` | `ubuntu:26.04` + Terraform + SemaphoreUI + Ansible | `linux/amd64`, `linux/arm64` | Operational DevOps All-in-One (`MIT AND BUSL-1.1`) |

* **Build Serialization:** Local validations default to `BAKE_JOBS=1` on constrained hosts (`QA_MAX_CONCURRENT_CONTAINERS=1`); operators on multi-core build hosts may override via `-j N`.
* **Pre-Push Verification:** Releases MUST pass Dockerfile IaC validation (`trivy config`), offline functional tests (`example/`), and image vulnerability checks (`Trivy HIGH/CRITICAL = 0`) before pushing multi-arch manifests.

---

## 3. Licensing & Third-Party Software Policy

* **OCI Metadata (`org.opencontainers.image.licenses`):** `MIT AND BUSL-1.1`.
* **Policy:** Repository definitions (`Dockerfile`, `Dockerfile-base`, `docker-bake*.hcl`, `build*.sh`, `entrypoint.sh`, `configuraraws`, `example/`, docs) are distributed under the [MIT License (`MIT`)](LICENSE), and **both** OCI images declare `org.opencontainers.image.licenses="MIT AND BUSL-1.1"`. Bundled open-source tools (`TFLint`/`hashicorp/aws` `MPL-2.0`, `Conftest`/`AWS CLI`/`Google Cloud CLI` `Apache-2.0`, `SemaphoreUI` `MIT`, `Ansible` `GPL-3.0-or-later`, `s3fs` `GPL-2.0-or-later`) retain their upstream licenses.

> **HashiCorp Terraform (`BUSL-1.1`) Compliance Notice:** Terraform `>= 1.6` is licensed under the Business Source License 1.1 (`BUSL-1.1`; upstream license preserved at `/usr/share/licenses/terraform/LICENSE` in `sinfallas/base-terraform`). Internal/production use is permitted, but **offering `sinfallas/base-terraform` or `sinfallas/terraform-all-in-one` (SemaphoreUI + Terraform) to third parties as a paid competitive or hosted SaaS offering violates HashiCorp's `BUSL-1.1` Additional Use Grant**. For unrestricted OSI open-source IaC, use [`sinfallas/base-opentofu`](https://hub.docker.com/r/sinfallas/base-opentofu) or [`sinfallas/opentofu-all-in-one`](https://hub.docker.com/r/sinfallas/opentofu-all-in-one) (`MPL-2.0`).

---

## 4. Security, Supply-Chain & Exclusive Packaging Policy

- **Minimal QA Runner (`sinfallas/base-terraform`):** Fixed to `USER 10001:10001` (`appuser`), `HOME=/tmp`, zero daemons, validated offline under `--network none --read-only --cap-drop=ALL --security-opt=no-new-privileges:true`.
- **Operational Image (`sinfallas/terraform-all-in-one`):** Multi-arch DevOps toolbox/SemaphoreUI server (`ubuntu:26.04`); operators MUST change default SemaphoreUI bootstrap credentials on first login and avoid exposing port `3000` publicly without TLS/auth.
- **Source-Built Go Binaries & Blocking Trivy Gate:** `terraform`, `tflint`, and `conftest` compiled from commit-pinned Go 1.27 sources; both images pass pinned Aqua Trivy scans with **0 HIGH/CRITICAL findings**.
- **Exclusive Linux Packaging Policy:** Distribution is strictly OCI/Docker images (Docker Hub) and Launchpad.net PPAs for native tools outside this repo; no ad-hoc `.deb`/`.rpm` packager scripts or distro-packaging CI jobs may be added.
- **Secret Hygiene (`SEC-06`):** No API keys, registry tokens, private keys, or internal host credentials may ever be committed or baked into image layers.

---

## 5. Documentation & Ecosystem Sync

* **Docker Hub Overview:** `DOCKERHUB-base.md, DOCKERHUB.md` is the canonical source for Docker Hub repository overview(s).
* **Unified Docs Portal (`docs-11x`):** Cross-project documentation updates for `https://docs-11x.tecnoconsultores.net/qa-11x/docker-images/` are submitted via the `docs-11x` Single-Writer Inbox (`propuestas/`) workflow rather than direct edits from sibling repositories.
* **Fleet Orchestrator:** Registered in `dockerqa/buildqa.sh` (`ALL_REPOS`).
