# Security Policy — `sinfallas/base-terraform` / `sinfallas/terraform-all-in-one`

## 1. Supported Image Tracks

Security rebuilds and Trivy CVE updates are provided exclusively for active image tracks:

| Tag / Image | Base OS / Toolchain | Architectures | Status |
| :--- | :--- | :--- | :--- |
| `sinfallas/base-terraform:latest`, `:1.17` | `debian:trixie-slim` + Terraform `1.17.3` | `linux/amd64`, `linux/arm64` | Minimal Non-Root QA (`USER 10001:10001`, `MIT AND BUSL-1.1`) |
| `sinfallas/terraform-all-in-one:latest` | `ubuntu:26.04` + Terraform + SemaphoreUI + Ansible | `linux/amd64`, `linux/arm64` | Operational DevOps All-in-One (`MIT AND BUSL-1.1`) |

Retired tracks moved under `EOL/` (where applicable) receive no security rebuilds.

---

## 2. Hardening Baseline

- **Minimal QA Runner (`sinfallas/base-terraform`):** Fixed to `USER 10001:10001` (`appuser`), `HOME=/tmp`, zero daemons, validated offline under `--network none --read-only --cap-drop=ALL --security-opt=no-new-privileges:true`.
- **Operational Image (`sinfallas/terraform-all-in-one`):** Multi-arch DevOps toolbox/SemaphoreUI server (`ubuntu:26.04`); operators MUST change default SemaphoreUI bootstrap credentials on first login and avoid exposing port `3000` publicly without TLS/auth.
- **Source-Built Go Binaries & Blocking Trivy Gate:** `terraform`, `tflint`, and `conftest` compiled from commit-pinned Go 1.27 sources; both images pass pinned Aqua Trivy scans with **0 HIGH/CRITICAL findings**.
- **Secret Hygiene (`SEC-06`):** No secrets, private keys, or credentials are stored in source files, build arguments, or image layers.

---

## 3. Reporting a Vulnerability

If you discover a security vulnerability, CVE regression, or supply-chain concern in `sinfallas/base-terraform` / `sinfallas/terraform-all-in-one`:

1. **Do NOT open a public issue** containing active exploit details.
2. Report privately via [GitHub Security Advisories](https://github.com/tecno-consultores/terraform-all-in-one/security/advisories/new) or contact the maintainer directly at `sinfallas@gmail.com`.
3. Include the affected image tag/digest (`docker inspect`), architecture (`amd64`/`arm64`), reproduction command, and Trivy/SBOM output if applicable.
4. Confirmed `CRITICAL` and `HIGH` vulnerabilities with upstream fixes are rebuilt and certified as soon as fixed base packages are published.
