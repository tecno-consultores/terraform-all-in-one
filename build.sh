#!/usr/bin/env bash
# Made by Sinfallas <sinfallas@gmail.com>
# SPDX-License-Identifier: MIT
# License: MIT
# Unified orchestrator for the Terraform image family:
#   1) sinfallas/base-terraform       (multi-arch :1.17, :stable, :latest via build-base.sh)
#   2) sinfallas/terraform-all-in-one (multi-arch :latest via docker-bake.hcl release-allinone)

set -euo pipefail

if [[ "$EUID" -eq 0 ]]; then
  printf '\033[0;31mERROR: NO debe ejecutarse como root.\033[0m\n' >&2
  exit 1
fi

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

readonly BAKE_FILE="${SCRIPT_DIR}/docker-bake.hcl"
readonly BUILDER_NAME="${BUILDER_NAME:-container-builder}"

MODE="release"
BASE_ONLY=0
PASS_ARGS=()

for arg in "$@"; do
  case "$arg" in
    --base-only)
      BASE_ONLY=1
      ;;
    --print)
      MODE="print"
      PASS_ARGS+=("$arg")
      ;;
    --check)
      MODE="check"
      PASS_ARGS+=("$arg")
      ;;
    --arm64-check)
      MODE="arm64-check"
      PASS_ARGS+=("$arg")
      ;;
    --validate-only)
      MODE="validate-only"
      PASS_ARGS+=("$arg")
      ;;
    --local)
      MODE="local"
      PASS_ARGS+=("$arg")
      ;;
    -h | --help)
      cat <<EOF
Uso: ${BASH_SOURCE[0]} [opciones]

Orquesta la familia de imágenes Terraform:
  1. ./build-base.sh   -> sinfallas/base-terraform (:1.17, :stable, :latest multi-arch QA-11X)
  2. release-allinone  -> sinfallas/terraform-all-in-one (:latest multi-arch SemaphoreUI)

Opciones compatibles:
  --base-only      Ejecuta únicamente sinfallas/base-terraform (omite release-allinone).
  --print          Muestra los planes resueltos de Bake y sale.
  --check          Ejecuta validaciones estáticas (Bake + Trivy config) y sale.
  --arm64-check    Valida únicamente sinfallas/base-terraform en linux/arm64.
  --validate-only  Valida base-terraform sin etiquetar ni publicar.
  --local          Compila, valida y etiqueta localmente sin publicar.
  -j, --jobs N     Concurrencia máxima de Bake (reenviado a build-base.sh).
  -h, --help       Muestra esta ayuda.
EOF
      exit 0
      ;;
    *)
      PASS_ARGS+=("$arg")
      ;;
  esac
done

CREATED_BUILDER=0
# shellcheck disable=SC2329 # invoked indirectly via EXIT trap
limpiar_builder() {
  if [[ "$CREATED_BUILDER" -eq 1 ]]; then
    docker buildx rm -f "$BUILDER_NAME" >/dev/null 2>&1 || true
    CREATED_BUILDER=0
  fi
}
trap limpiar_builder EXIT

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

CURRENT_DATE="${BUILD_DATE:-$(date -u +'%Y-%m-%dT%H:%M:%SZ')}"
export BUILD_DATE="$CURRENT_DATE"

printf '\033[1;34m==> [1/2] sinfallas/base-terraform (build-base.sh)...\033[0m\n'
"${SCRIPT_DIR}/build-base.sh" "${PASS_ARGS[@]+"${PASS_ARGS[@]}"}"

if [[ "$BASE_ONLY" -eq 1 || "$MODE" == "arm64-check" ]]; then
  printf '\033[1;32m==> Finalizado (sinfallas/base-terraform).\033[0m\n'
  exit 0
fi

case "$MODE" in
  print)
    printf '\033[1;34m==> [2/2] Plan de sinfallas/terraform-all-in-one (release-allinone)...\033[0m\n'
    env BUILD_DATE="$CURRENT_DATE" docker buildx bake --file "$BAKE_FILE" --print release-allinone
    ;;
  check)
    printf '\033[1;34m==> [2/2] Validación Bake de sinfallas/terraform-all-in-one (release-allinone)...\033[0m\n'
    env BUILD_DATE="$CURRENT_DATE" docker buildx bake --file "$BAKE_FILE" --check release-allinone
    ;;
  validate-only)
    printf '\033[1;34m==> [2/2] Omitiendo publicación de sinfallas/terraform-all-in-one (--validate-only).\033[0m\n'
    ;;
  local)
    printf '\033[1;34m==> [2/2] Compilando sinfallas/terraform-all-in-one:latest localmente...\033[0m\n'
    asegurar_builder
    env BUILD_DATE="$CURRENT_DATE" docker buildx bake --builder "$BUILDER_NAME" --file "$BAKE_FILE" --set release-allinone.platform=linux/amd64 --load release-allinone
    ;;
  release)
    printf '\033[1;34m==> [2/2] Compilando y publicando sinfallas/terraform-all-in-one:latest...\033[0m\n'
    asegurar_builder
    env BUILD_DATE="$CURRENT_DATE" docker buildx bake --builder "$BUILDER_NAME" --file "$BAKE_FILE" --push release-allinone
    ;;
esac

printf '\033[1;32m==> Finalizado correctamente.\033[0m\n'
exit 0
