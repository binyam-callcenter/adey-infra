#!/usr/bin/env bash
set -euo pipefail

ADEY_HOME="${ADEY_HOME:-/opt/adey}"
GITHUB_ORG="${GITHUB_ORG:-binyam-callcenter}"

VALIDATE_ONLY=false
DRY_RUN=false

usage() {
  cat <<EOF
Usage: $(basename "$0") [OPTIONS]

Idempotently clone/pull, validate, and deploy Adey open-source services.

Options:
  --validate-only   Clone/pull repos and validate compose configs without starting containers
  --dry-run         Print actions that would be taken without modifying containers
  -h, --help        Show this help message

Environment:
  ADEY_HOME         Target directory for service repos (default: /opt/adey)
  GITHUB_ORG        GitHub organization/owner (default: binyam-callcenter)
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --validate-only)
      VALIDATE_ONLY=true
      shift
      ;;
    --dry-run)
      DRY_RUN=true
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

# Ordered startup sequence
REPOS=(
  "adey-uptime-kuma"
  "adey-grafana-prometheus"
  "adey-meilisearch"
  "adey-chatwoot"
  "adey-cal-com"
  "adey-documenso"
  "adey-twenty-crm"
  "adey-listmonk"
  "adey-n8n"
  "adey-postiz"
  "adey-posthog"
  "adey-plausible"
)

if [[ "$DRY_RUN" == false ]]; then
  mkdir -p "$ADEY_HOME"
fi

FAILED_SERVICES=()
SKIPPED_SERVICES=()
STARTED_SERVICES=()

for repo in "${REPOS[@]}"; do
  repo_dir="$ADEY_HOME/$repo"
  repo_url="https://github.com/${GITHUB_ORG}/${repo}.git"

  echo "============================================================"
  echo "Service: $repo"
  echo "============================================================"

  # 1. Clone or pull
  if [[ -d "$repo_dir/.git" ]]; then
    echo "-> Updating existing repository in $repo_dir"
    if [[ "$DRY_RUN" == true ]]; then
      echo "   [dry-run] git -C $repo_dir pull --ff-only"
    else
      if git -C "$repo_dir" rev-parse --verify HEAD >/dev/null 2>&1; then
        git -C "$repo_dir" pull --ff-only || {
          echo "   [warn] git pull failed for $repo; continuing with local state" >&2
        }
      else
        echo "   [skip] $repo has no commits yet (empty repository)"
        SKIPPED_SERVICES+=("$repo (empty repo)")
        continue
      fi
    fi
  else
    echo "-> Cloning $repo_url into $repo_dir"
    if [[ "$DRY_RUN" == true ]]; then
      echo "   [dry-run] git clone $repo_url $repo_dir"
      continue
    else
      if ! git clone "$repo_url" "$repo_dir"; then
        echo "   [warn] Failed to clone $repo_url" >&2
        FAILED_SERVICES+=("$repo (clone failed)")
        continue
      fi
    fi
  fi

  # Check if compose file exists (skip empty repos)
  if [[ ! -f "$repo_dir/docker-compose.yml" && ! -f "$repo_dir/compose.yaml" ]]; then
    echo "   [skip] No docker-compose.yml found in $repo_dir (repo may be empty)"
    SKIPPED_SERVICES+=("$repo (no compose file)")
    continue
  fi

  # 2. Validate compose configuration
  env_file_for_validation="$repo_dir/.env"
  if [[ ! -f "$env_file_for_validation" ]]; then
    env_file_for_validation="$repo_dir/.env.example"
  fi

  if [[ ! -f "$env_file_for_validation" ]]; then
    echo "   [error] Neither .env nor .env.example found in $repo_dir" >&2
    FAILED_SERVICES+=("$repo (missing env file)")
    continue
  fi

  echo "-> Validating compose config using $(basename "$env_file_for_validation")"
  if [[ "$DRY_RUN" == true ]]; then
    echo "   [dry-run] docker compose --env-file $env_file_for_validation config --quiet"
  else
    if ! (cd "$repo_dir" && docker compose --env-file "$env_file_for_validation" config --quiet); then
      echo "   [error] Compose validation failed for $repo" >&2
      FAILED_SERVICES+=("$repo (compose config invalid)")
      continue
    fi
    echo "   [ok] Compose config valid"
  fi

  if [[ "$VALIDATE_ONLY" == true ]]; then
    continue
  fi

  # 3. Refuse to start if .env is missing or still contains placeholders
  if [[ ! -f "$repo_dir/.env" ]]; then
    echo "   [refused] $repo_dir/.env is missing. Copy .env.example to .env and fill secrets first." >&2
    FAILED_SERVICES+=("$repo (missing .env)")
    continue
  fi

  if grep -qE '(CHANGE_ME|REPLACE_WITH_|replace_with_)' "$repo_dir/.env"; then
    echo "   [refused] $repo_dir/.env still contains placeholder values (CHANGE_ME / REPLACE_WITH_)." >&2
    FAILED_SERVICES+=("$repo (unreplaced placeholders in .env)")
    continue
  fi

  # 4. Start service
  echo "-> Starting $repo"
  if [[ "$DRY_RUN" == true ]]; then
    echo "   [dry-run] (cd $repo_dir && docker compose up -d)"
    STARTED_SERVICES+=("$repo (dry-run)")
  else
    if (cd "$repo_dir" && docker compose up -d); then
      STARTED_SERVICES+=("$repo")
    else
      echo "   [error] Failed to start $repo" >&2
      FAILED_SERVICES+=("$repo (up -d failed)")
    fi
  fi
done

echo ""
echo "============================================================"
echo "Summary"
echo "============================================================"
if [[ "$VALIDATE_ONLY" == true ]]; then
  echo "Mode: validate-only"
elif [[ "$DRY_RUN" == true ]]; then
  echo "Mode: dry-run"
else
  echo "Mode: deploy"
fi

echo "Started (${#STARTED_SERVICES[@]}): ${STARTED_SERVICES[*]:-none}"
echo "Skipped (${#SKIPPED_SERVICES[@]}): ${SKIPPED_SERVICES[*]:-none}"
echo "Failed  (${#FAILED_SERVICES[@]}): ${FAILED_SERVICES[*]:-none}"

if [[ "$VALIDATE_ONLY" == false && "$DRY_RUN" == false && ${#STARTED_SERVICES[@]} -gt 0 ]]; then
  echo ""
  echo "============================================================"
  echo "Service Status"
  echo "============================================================"
  for svc in "${STARTED_SERVICES[@]}"; do
    echo "--- $svc ---"
    (cd "$ADEY_HOME/$svc" && docker compose ps) || true
  done
fi

if [[ ${#FAILED_SERVICES[@]} -gt 0 ]]; then
  exit 1
fi
