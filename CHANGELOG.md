# Changelog

All notable changes to `sinfallas/terraform-all-in-one` and `sinfallas/base-terraform` are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.2] - 2027-01-02

### Added
- Added repository governance and security documentation: `GOVERNANCE.md`, `CONTRIBUTING.md`, and `SECURITY.md`, explicitly documenting the `MIT AND BUSL-1.1` licensing policy, third-party notices, `Rule Zero` hardening baseline, and GitHub Security Advisories workflow.
- Linked governance and security policies across `README*.md` and `DOCKERHUB-base.md, DOCKERHUB.md`.

## [1.0.1] - 2027-01-02

### Changed
- Relicensed repository definitions, `Dockerfile`, `Dockerfile-base`, `build*.sh`, `entrypoint.sh`, `configuraraws`, `README*.md`, and `DOCKERHUB*.md` from `GPL-2.0-only` to `MIT`, setting explicit OCI metadata `org.opencontainers.image.licenses="MIT AND BUSL-1.1"` on both images.
- Preserved HashiCorp Terraform's upstream `LICENSE` file inside `sinfallas/base-terraform` at `/usr/share/licenses/terraform/LICENSE`.
- Added explicit **Third-Party Image Software & `BUSL-1.1` Warning** (including paid competitive/SaaS offering restrictions when pairing SemaphoreUI with Terraform, and pointing to `sinfallas/opentofu-all-in-one` / `sinfallas/base-opentofu` for `MPL-2.0` open-source IaC).

## [1.0.0] - 2026-12-31

### Added
- Added hardened non-root (`10001:10001`), multi-architecture (`linux/amd64`, `linux/arm64`) `Dockerfile-base` for `sinfallas/base-terraform` (`:1.17`, `:stable`, `:latest`) built on `debian:trixie-slim` with commit-pinned Go `1.27` builds of Terraform `1.17.3`, `tflint` `0.66.0`, and OPA/Rego `conftest` `0.71.1`.
- Added `build-base.sh`, unified `build.sh` orchestrator, `docker-bake.hcl`, offline `example-base/` validation suite (fmt, validate, test, tflint, conftest), and Trivy `0.76.2` (`HIGH,CRITICAL = 0`) gate.
- Added standalone Docker Hub overviews (`DOCKERHUB.md`, `DOCKERHUB-base.md`) and dedicated `README-base.md`.
- Migrated legacy `changelog` to Keep a Changelog format (`CHANGELOG.md`).

### Security
- Pruned unused Canonical `/usr/bin/pebble` binary (`/usr/bin/pebble`, `/var/lib/pebble`) embedded in `ubuntu:26.04` from `Dockerfile` (`sinfallas/terraform-all-in-one`) and rebuilt with updated Ubuntu `26.04` security packages.

## [2026-09-20]

### Changed
- Refreshed `sinfallas/terraform-all-in-one` dependencies, `README.md`, `docker-compose.yml`, and AWS provider mirror setup.

## [2026-07-27]

### Added
- Initial release of `sinfallas/terraform-all-in-one` combining Terraform, pre-cached AWS provider mirror (`init-aws.tf`), AWS CLI v2, Google Cloud CLI, Ansible, and SemaphoreUI (`config.json`, `entrypoint.sh`, `configuraraws`, `docker-compose.yml`).
