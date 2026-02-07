#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if ! command -v flutter >/dev/null 2>&1; then
  echo "flutter is required but not installed"
  exit 1
fi

bootstrap_app() {
  local app_dir="$1"
  local project_name="$2"
  local org="$3"
  local platforms="$4"

  if [ -f "$app_dir/pubspec.yaml" ]; then
    echo "Bootstrapping $app_dir"
    (cd "$ROOT_DIR" && flutter create --project-name "$project_name" --org "$org" --platforms "$platforms" "$app_dir")
  else
    echo "Skipping missing app directory: $app_dir"
  fi
}

bootstrap_app "apps/mobile" "uniffiti_mobile" "com.uniffiti" "android,ios"
bootstrap_app "apps/web" "uniffiti_web" "com.uniffiti" "web"

echo "Flutter platform bootstrap complete"
