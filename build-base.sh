#!/usr/bin/env bash
# Made by Sinfallas <sinfallas@gmail.com>
# SPDX-License-Identifier: MIT
# License: MIT
# Dedicated QA-11X build & certification script for Dockerfile-base (sinfallas/base-terraform)

set -euo pipefail

if [[ "$EUID" -eq 0 ]]; then
  printf '\033[0;31mERROR: NO debe ejecutarse como root.\033[0m\n' >&2
  exit 1
fi

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

readonly IMAGE_NAME="sinfallas/base-terraform"
readonly TERRAFORM_MINOR="${TERRAFORM_MINOR:-1.17}"
readonly BUILDER_NAME="${BUILDER_NAME:-container-builder}"
readonly BAKE_FILE="${SCRIPT_DIR}/docker-bake.hcl"
readonly PLATFORMS="${PLATFORMS:-linux/arm64,linux/amd64}"
readonly TRIVY_IMAGE="aquasec/trivy:0.76.2@sha256:8f6bb947dbc528902e11f2f5be52f7b519f6a39d5d148f41166f2040499768fb"
readonly TRIVY_DB_REPOS="public.ecr.aws/aquasecurity/trivy-db:2,ghcr.io/aquasecurity/trivy-db:2,mirror.gcr.io/aquasec/trivy-db:2"

LOCAL_ONLY=0
VALIDATE_ONLY=0
ARM64_CHECK=0
PRINT_ONLY=0
CHECK_ONLY=0
BAKE_JOBS="${BAKE_JOBS:-2}"

usage() {
  cat <<EOF
Uso: ${BASH_SOURCE[0]} [opciones]

Opciones:
  --local          Compila Dockerfile-base en plataforma local, valida example-base/ (positivo + negativo) + Trivy y etiqueta :${TERRAFORM_MINOR}, :stable y :latest sin publicar.
  --validate-only  Compila y valida example-base/ + Trivy sin etiquetar ni publicar.
  --arm64-check    Compila y valida linux/arm64 sin publicar.
  --print          Muestra el plan resuelto de docker-bake.hcl y sale.
  --check          Ejecuta docker buildx bake --check y trivy config sobre Dockerfile-base.
  -j, --jobs N     Concurrencia máxima de Bake (por defecto: ${BAKE_JOBS}).
  -h, --help       Muestra esta ayuda.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --local)
      LOCAL_ONLY=1
      shift
      ;;
    --validate-only)
      VALIDATE_ONLY=1
      shift
      ;;
    --arm64-check)
      ARM64_CHECK=1
      shift
      ;;
    --print)
      PRINT_ONLY=1
      shift
      ;;
    --check)
      CHECK_ONLY=1
      shift
      ;;
    -j | --jobs)
      if [[ $# -lt 2 || ! "$2" =~ ^[1-9][0-9]*$ ]]; then
        printf '\033[0;31mERROR: --jobs requiere un entero positivo.\033[0m\n' >&2
        exit 1
      fi
      BAKE_JOBS="$2"
      shift 2
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      printf '\033[0;31mERROR: Opción desconocida: %s\033[0m\n' "$1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

readonly LOCAL_ONLY VALIDATE_ONLY ARM64_CHECK PRINT_ONLY CHECK_ONLY BAKE_JOBS

case "$(uname -m)" in
  x86_64 | amd64) HOST_PLATFORM="linux/amd64" ;;
  aarch64 | arm64) HOST_PLATFORM="linux/arm64" ;;
  *)
    printf '\033[0;31mERROR: Arquitectura de host no soportada: %s.\033[0m\n' "$(uname -m)" >&2
    exit 1
    ;;
esac
readonly HOST_PLATFORM

CREATED_BUILDER=0
ACTIVE_TMP_DIR=""
# shellcheck disable=SC2329 # invoked indirectly via EXIT trap
limpiar_recursos_temporales() {
  docker image rm -f "${IMAGE_NAME}:validate-${TERRAFORM_MINOR}" "${IMAGE_NAME}:validate-arm64-${TERRAFORM_MINOR}" >/dev/null 2>&1 || true
  if [[ -n "$ACTIVE_TMP_DIR" && -d "$ACTIVE_TMP_DIR" ]]; then
    rm -rf "$ACTIVE_TMP_DIR" >/dev/null 2>&1 || true
  fi
  if [[ "$CREATED_BUILDER" -eq 1 ]]; then
    docker buildx rm -f "$BUILDER_NAME" >/dev/null 2>&1 || true
    CREATED_BUILDER=0
  fi
}
trap limpiar_recursos_temporales EXIT

if ! docker info >/dev/null 2>&1 || ! docker buildx version >/dev/null 2>&1; then
  printf '\033[0;31mERROR: Docker o docker buildx no están disponibles.\033[0m\n' >&2
  exit 1
fi

if [[ ! -f "${SCRIPT_DIR}/Dockerfile-base" || ! -f "$BAKE_FILE" || ! -f "${SCRIPT_DIR}/example-base/main.tf" ]]; then
  printf '\033[0;31mERROR: Faltan Dockerfile-base, docker-bake.hcl o example-base/main.tf en %s.\033[0m\n' "$SCRIPT_DIR" >&2
  exit 1
fi

CURRENT_DATE="${BUILD_DATE:-$(date -u +'%Y-%m-%dT%H:%M:%SZ')}"
readonly CURRENT_DATE

auditar_trivy_config() {
  printf '\033[1;33m==> Auditando Dockerfile-base con Trivy config...\033[0m\n'
  docker run --rm --restart=no --network none \
    -v "${SCRIPT_DIR}/Dockerfile-base:/src/Dockerfile-base:ro" \
    "$TRIVY_IMAGE" config \
    --file-patterns 'dockerfile:^Dockerfile-base$' \
    --severity HIGH,CRITICAL \
    --exit-code 1 \
    /src
}

if [[ "$PRINT_ONLY" -eq 1 ]]; then
  env BASE_IMAGE_NAME="$IMAGE_NAME" TERRAFORM_MINOR="$TERRAFORM_MINOR" BUILD_DATE="$CURRENT_DATE" \
    HOST_PLATFORM="$HOST_PLATFORM" PLATFORMS="$PLATFORMS" \
    docker buildx bake --file "$BAKE_FILE" --print validate-base validate-base-arm64 release-base release-allinone
  exit 0
fi

if [[ "$CHECK_ONLY" -eq 1 ]]; then
  env BASE_IMAGE_NAME="$IMAGE_NAME" TERRAFORM_MINOR="$TERRAFORM_MINOR" BUILD_DATE="$CURRENT_DATE" \
    HOST_PLATFORM="$HOST_PLATFORM" PLATFORMS="$PLATFORMS" \
    docker buildx bake --file "$BAKE_FILE" --check validate-base release-base
  auditar_trivy_config
  exit 0
fi

asegurar_builder() {
  local platforms_info
  if ! docker buildx inspect "$BUILDER_NAME" >/dev/null 2>&1; then
    docker buildx create --name "$BUILDER_NAME" --driver docker-container --bootstrap >/dev/null
    CREATED_BUILDER=1
  fi
  platforms_info="$(docker buildx inspect --bootstrap "$BUILDER_NAME")"
  if [[ "$platforms_info" != *"linux/arm64"* || "$platforms_info" != *"linux/amd64"* ]]; then
    docker run --privileged --rm tonistiigi/binfmt --install all
    docker buildx inspect --bootstrap "$BUILDER_NAME" >/dev/null
  fi
}

validar_imagen() {
  local test_tag="$1"
  local expected_arch="${2:-}"
  local host_uid host_gid source_label img_arch img_user tmp_dir
  local run_platform_args=()
  local can_exec_arch=1
  host_uid="$(id -u)"
  host_gid="$(id -g)"

  printf '\033[1;33m==> Validando %s en modo no-root, read-only y air-gapped usando example-base/ intacto...\033[0m\n' "$test_tag"
  source_label="$(docker image inspect --format '{{index .Config.Labels "org.opencontainers.image.source"}}' "$test_tag")"
  img_arch="$(docker image inspect --format '{{.Architecture}}' "$test_tag")"
  img_user="$(docker image inspect --format '{{.Config.User}}' "$test_tag")"
  if [[ "$source_label" != "https://github.com/tecno-consultores/terraform-all-in-one" ]]; then
    printf '\033[0;31mERROR: Label oci.source inesperado: %s\033[0m\n' "$source_label" >&2
    exit 1
  fi
  if [[ "$img_user" != "10001:10001" ]]; then
    printf '\033[0;31mERROR: Usuario de imagen inesperado (se esperaba 10001:10001): %s\033[0m\n' "$img_user" >&2
    exit 1
  fi
  if [[ "$expected_arch" == "aarch64" ]]; then
    if [[ "$img_arch" != "arm64" ]]; then
      printf '\033[0;31mERROR: Arquitectura OCI inesperada (se esperaba arm64): %s\033[0m\n' "$img_arch" >&2
      exit 1
    fi
    run_platform_args=(--platform linux/arm64)
    if [[ "$(uname -m)" != "aarch64" && "$(uname -m)" != "arm64" && ! -f /proc/sys/fs/binfmt_misc/qemu-aarch64 ]]; then
      can_exec_arch=0
      printf '\033[1;33m⚠️ Host sin binfmt_misc/qemu-aarch64; validando arm64 por ejecución build-time + OCI metadata + Trivy image.\033[0m\n'
    fi
  fi

  if [[ "$can_exec_arch" -eq 1 ]]; then
    docker run --rm --restart=no --network none --read-only \
      --cap-drop=ALL --security-opt=no-new-privileges:true \
      --tmpfs /tmp:rw,noexec,nosuid,nodev \
      "${run_platform_args[@]+"${run_platform_args[@]}"}" \
      -e "EXPECTED_ARCH=${expected_arch}" \
      "$test_tag" bash -euo pipefail -c '
        [[ "$(id -u)" -eq 10001 ]]
        if [[ -n "${EXPECTED_ARCH}" ]]; then
          [[ "$(uname -m)" == "${EXPECTED_ARCH}" ]]
        fi
        [[ "${TF_IN_AUTOMATION:-}" == "1" ]]
        [[ "${CHECKPOINT_DISABLE:-}" == "1" ]]
        terraform version >/dev/null
        tflint --version >/dev/null
        conftest --version >/dev/null
        git --version >/dev/null
        jq --version >/dev/null
      '

    tmp_dir="$(mktemp -d)"
    ACTIVE_TMP_DIR="$tmp_dir"
    mkdir -p "${tmp_dir}/work" "${tmp_dir}/plugin-cache"
    cp -a "${SCRIPT_DIR}/example-base/." "${tmp_dir}/work/"

    docker run --rm --restart=no \
      --network none \
      --read-only \
      --cap-drop=ALL \
      --security-opt=no-new-privileges:true \
      --tmpfs /tmp:rw,noexec,nosuid,nodev \
      "${run_platform_args[@]+"${run_platform_args[@]}"}" \
      -u "${host_uid}:${host_gid}" \
      -e HOME=/tmp \
      -e TF_PLUGIN_CACHE_DIR=/terraform/plugin-cache \
      -v "${tmp_dir}/work:/workspace" \
      -v "${tmp_dir}/plugin-cache:/terraform/plugin-cache" \
      -w /workspace \
      "$test_tag" \
      bash -euo pipefail -c '
        terraform fmt -check -recursive
        terraform init -backend=false -input=false >/dev/null
        terraform validate
        terraform test
        tflint --recursive
        conftest test --policy policy main.tf

        # Negativo 1: formato HCL inválido debe fallar terraform fmt -check
        mkdir -p /tmp/neg-fmt
        printf "variable \"x\" {\ntype=string\n}\n" > /tmp/neg-fmt/bad.tf
        if terraform fmt -check /tmp/neg-fmt >/dev/null 2>&1; then
          echo "ERROR: terraform fmt -check no rechazó /tmp/neg-fmt/bad.tf" >&2
          exit 1
        fi

        # Negativo 2: variable sin tipo ni descripción debe fallar tflint
        mkdir -p /tmp/neg-tflint
        cp .tflint.hcl /tmp/neg-tflint/.tflint.hcl
        printf "variable \"untyped_var\" {}\n" > /tmp/neg-tflint/bad.tf
        if tflint --chdir=/tmp/neg-tflint >/dev/null 2>&1; then
          echo "ERROR: tflint no rechazó /tmp/neg-tflint/bad.tf" >&2
          exit 1
        fi

        # Negativo 3: ingress 0.0.0.0/0 debe fallar conftest
        mkdir -p /tmp/neg-conftest
        cat <<'"'"'HCL'"'"' > /tmp/neg-conftest/bad_sg.tf
resource "aws_security_group" "open_all" {
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
HCL
        if conftest test --policy policy /tmp/neg-conftest/bad_sg.tf >/dev/null 2>&1; then
          echo "ERROR: conftest no rechazó /tmp/neg-conftest/bad_sg.tf" >&2
          exit 1
        fi

        # Negativo 4: aserción falsa debe fallar terraform test
        mkdir -p /tmp/neg-test/tests
        cp main.tf /tmp/neg-test/main.tf
        cat <<'"'"'HCL'"'"' > /tmp/neg-test/tests/fail.tftest.hcl
run "must_fail" {
  command = plan
  assert {
    condition     = output.resource_prefix == "wrong-value"
    error_message = "Expected intentional failure"
  }
}
HCL
        if terraform -chdir=/tmp/neg-test test >/dev/null 2>&1; then
          echo "ERROR: terraform test no rechazó /tmp/neg-test/tests/fail.tftest.hcl" >&2
          exit 1
        fi
      '

    rm -rf "$tmp_dir"
    ACTIVE_TMP_DIR=""
  fi

  printf '\033[1;33m==> Auditando %s con Trivy image (HIGH/CRITICAL = 0)...\033[0m\n' "$test_tag"
  docker run --rm --restart=no \
    -v /var/run/docker.sock:/var/run/docker.sock:ro \
    -v qa11x_trivy_cache:/root/.cache/trivy \
    "$TRIVY_IMAGE" image \
    --db-repository "$TRIVY_DB_REPOS" \
    --severity HIGH,CRITICAL \
    --ignore-unfixed \
    --exit-code 1 \
    "$test_tag"
}

asegurar_builder
auditar_trivy_config

if [[ "$ARM64_CHECK" -eq 1 ]]; then
  printf '\033[1;34m==> [ARM64] Compilando y validando linux/arm64...\033[0m\n'
  env BASE_IMAGE_NAME="$IMAGE_NAME" TERRAFORM_MINOR="$TERRAFORM_MINOR" BUILD_DATE="$CURRENT_DATE" \
    HOST_PLATFORM="$HOST_PLATFORM" PLATFORMS="$PLATFORMS" \
    docker buildx bake --builder "$BUILDER_NAME" --file "$BAKE_FILE" --jobs "$BAKE_JOBS" validate-base-arm64
  validar_imagen "${IMAGE_NAME}:validate-arm64-${TERRAFORM_MINOR}" "aarch64"
  printf '\033[1;32m✔ Validación linux/arm64 completada con éxito.\033[0m\n'
  exit 0
fi

printf '\033[1;34m==> [1/3] Compilando %s para %s con docker buildx bake...\033[0m\n' "$IMAGE_NAME" "$HOST_PLATFORM"
env BASE_IMAGE_NAME="$IMAGE_NAME" TERRAFORM_MINOR="$TERRAFORM_MINOR" BUILD_DATE="$CURRENT_DATE" \
  HOST_PLATFORM="$HOST_PLATFORM" PLATFORMS="$PLATFORMS" \
  docker buildx bake --builder "$BUILDER_NAME" --file "$BAKE_FILE" --jobs "$BAKE_JOBS" validate-base

printf '\033[1;34m==> [2/3] Validando %s...\033[0m\n' "$IMAGE_NAME"
validar_imagen "${IMAGE_NAME}:validate-${TERRAFORM_MINOR}"

if [[ "$LOCAL_ONLY" -eq 1 ]]; then
  docker tag "${IMAGE_NAME}:validate-${TERRAFORM_MINOR}" "${IMAGE_NAME}:${TERRAFORM_MINOR}"
  docker tag "${IMAGE_NAME}:validate-${TERRAFORM_MINOR}" "${IMAGE_NAME}:stable"
  docker tag "${IMAGE_NAME}:validate-${TERRAFORM_MINOR}" "${IMAGE_NAME}:latest"
  printf '\033[1;32m✔ Imagen local certificada y etiquetada como %s:%s, :stable y :latest.\033[0m\n' "$IMAGE_NAME" "$TERRAFORM_MINOR"
  exit 0
fi

if [[ "$VALIDATE_ONLY" -eq 1 ]]; then
  printf '\033[1;32m✔ Validación local completada (--validate-only).\033[0m\n'
  exit 0
fi

printf '\033[1;34m==> [2.5/3] Validación previa linux/arm64 antes de publicar...\033[0m\n'
env BASE_IMAGE_NAME="$IMAGE_NAME" TERRAFORM_MINOR="$TERRAFORM_MINOR" BUILD_DATE="$CURRENT_DATE" \
  HOST_PLATFORM="$HOST_PLATFORM" PLATFORMS="$PLATFORMS" \
  docker buildx bake --builder "$BUILDER_NAME" --file "$BAKE_FILE" --jobs "$BAKE_JOBS" validate-base-arm64
validar_imagen "${IMAGE_NAME}:validate-arm64-${TERRAFORM_MINOR}" "aarch64"

printf '\033[1;34m==> [3/3] Publicando %s multi-arch (%s)...\033[0m\n' "$IMAGE_NAME" "$PLATFORMS"
env BASE_IMAGE_NAME="$IMAGE_NAME" TERRAFORM_MINOR="$TERRAFORM_MINOR" BUILD_DATE="$CURRENT_DATE" \
  HOST_PLATFORM="$HOST_PLATFORM" PLATFORMS="$PLATFORMS" \
  docker buildx bake --builder "$BUILDER_NAME" --file "$BAKE_FILE" --jobs "$BAKE_JOBS" --push release-base

printf '\033[1;32mfinalizado...\033[0m\n'
exit 0
