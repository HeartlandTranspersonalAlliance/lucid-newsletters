#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

if command -v docker >/dev/null 2>&1; then
  compose=(docker compose)
elif command -v podman >/dev/null 2>&1; then
  compose=(podman compose)
else
  compose=()
fi

if ((${#compose[@]} > 0)); then
  "${compose[@]}" \
    --project-directory "${repo_dir}" \
    --env-file "${repo_dir}/.env.example" \
    -f "${repo_dir}/compose.yaml" \
    config --quiet
elif command -v yq >/dev/null 2>&1; then
  yq eval '.' "${repo_dir}/compose.yaml" >/dev/null
else
  echo "Docker Compose, Podman Compose, or yq is required" >&2
  exit 1
fi

if command -v shellcheck >/dev/null 2>&1; then
  shellcheck "${repo_dir}"/scripts/*.sh
fi

if command -v tofu >/dev/null 2>&1; then
  tofu -chdir="${repo_dir}/infra/ses-feedback" fmt -check
  tofu -chdir="${repo_dir}/infra/ses-feedback" init -backend=false -input=false
  tofu -chdir="${repo_dir}/infra/ses-feedback" validate
elif [[ "${REQUIRE_TOFU:-0}" == "1" ]]; then
  echo "OpenTofu is required but was not found" >&2
  exit 1
fi
