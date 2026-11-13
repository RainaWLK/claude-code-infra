#!/usr/bin/env bash
set -Eeuo pipefail

debug_enabled=false
if [[ "${DEBUG:-}" == "true" ]]; then
  debug_enabled=true
  if ! command -v perl >/dev/null 2>&1; then
    echo "Perl with Time::HiRes is required for DEBUG timing." >&2
    exit 1
  fi
  start_milliseconds="$(perl -MTime::HiRes=time -e 'printf "%.0f\n", time() * 1_000')"
fi

usage() {
  cat <<'EOF'
Usage: eks-token.sh --region REGION --cluster-name CLUSTER [--role-arn ARN]

Gets an EKS exec credential for kubeconfig and caches it per cluster.
If the cached token is missing or expires soon, a new one is requested from AWS.

Example kubeconfig fragment:
  users:
    - name: arn:aws:eks:us-west-2:123456789012:cluster/eks-dev
      user:
        exec:
          apiVersion: client.authentication.k8s.io/v1beta1
          command: /path/to/aws/eks-token.sh
          args:
            - --region
            - us-west-2
            - --cluster-name
            - eks-dev
            - --role-arn
            - arn:aws:iam::123456789012:role/EKSAdmin
EOF
}

region=""
cluster_name=""
role_arn=""
cache_dir="${XDG_CACHE_HOME:-${HOME}/.cache}/eks-token-cache"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --region)
      [[ $# -ge 2 ]] || { echo "Missing value for --region" >&2; usage >&2; exit 1; }
      region="$2"
      shift 2
      ;;
    --cluster-name)
      [[ $# -ge 2 ]] || { echo "Missing value for --cluster-name" >&2; usage >&2; exit 1; }
      cluster_name="$2"
      shift 2
      ;;
    --role-arn)
      [[ $# -ge 2 ]] || { echo "Missing value for --role-arn" >&2; usage >&2; exit 1; }
      role_arn="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

if [[ -z "$region" || -z "$cluster_name" ]]; then
  echo "Both --region and --cluster-name are required." >&2
  usage >&2
  exit 1
fi

if ! command -v aws >/dev/null 2>&1; then
  echo "aws CLI is required but not found in PATH." >&2
  exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "jq is required but not found in PATH." >&2
  exit 1
fi

mkdir -p "$cache_dir"

cache_key="${region}|${cluster_name}|${role_arn:-default}"
if command -v sha256sum >/dev/null 2>&1; then
  cache_hash="$(printf '%s' "$cache_key" | sha256sum | awk '{print $1}')"
else
  cache_hash="$(printf '%s' "$cache_key" | shasum -a 256 | awk '{print $1}')"
fi
cache_file="${cache_dir}/${cache_hash}.json"

expiration_to_epoch() {
  local value="$1"

  if command -v gdate >/dev/null 2>&1; then
    gdate -u -d "$value" +%s 2>/dev/null && return 0
  fi

  if date -u -d "$value" +%s >/dev/null 2>&1; then
    date -u -d "$value" +%s
    return 0
  fi

  if date -u -j -f "%Y-%m-%dT%H:%M:%SZ" "$value" +%s >/dev/null 2>&1; then
    date -u -j -f "%Y-%m-%dT%H:%M:%SZ" "$value" +%s
    return 0
  fi

  return 1
}

is_valid_cached_token() {
  local expiration="$1"
  local now_epoch
  local expiry_epoch

  [[ -n "$expiration" ]] || return 1

  expiry_epoch="$(expiration_to_epoch "$expiration")" || return 1
  now_epoch="$(date -u +%s)"

  (( expiry_epoch - now_epoch > 300 ))
}

print_exec_credential() {
  local token="$1"
  local expiration="$2"

  jq -nc --arg token "$token" --arg expiration "$expiration" '{
    kind: "ExecCredential",
    apiVersion: "client.authentication.k8s.io/v1beta1",
    status: {
      expirationTimestamp: $expiration,
      token: $token
    }
  }'
}

cache_hit=false
credential=""

if [[ -f "$cache_file" ]]; then
  cached_expiration="$(jq -r '.status.expirationTimestamp // empty' "$cache_file" 2>/dev/null || true)"
  cached_token="$(jq -r '.status.token // empty' "$cache_file" 2>/dev/null || true)"

  if [[ -n "$cached_expiration" && -n "$cached_token" ]] && is_valid_cached_token "$cached_expiration"; then
    credential="$(print_exec_credential "$cached_token" "$cached_expiration")"
    cache_hit=true
  fi
fi

if [[ "$cache_hit" == false ]]; then
  aws_args=(eks get-token --region "$region" --cluster-name "$cluster_name" --output json)
  if [[ -n "$role_arn" ]]; then
    aws_args+=(--role-arn "$role_arn")
  fi

  raw_output="$(aws "${aws_args[@]}")"

  cached_expiration="$(printf '%s' "$raw_output" | jq -r '.status.expirationTimestamp // empty')"
  cached_token="$(printf '%s' "$raw_output" | jq -r '.status.token // empty')"

  if [[ -z "$cached_expiration" || -z "$cached_token" ]]; then
    echo "aws eks get-token response did not include a token or expiration timestamp." >&2
    exit 1
  fi

  printf '%s' "$raw_output" > "$cache_file"
  credential="$(print_exec_credential "$cached_token" "$cached_expiration")"
fi

printf '%s\n' "$credential"

if [[ "$debug_enabled" == true ]]; then
  if [[ "$cache_hit" == true ]]; then
    echo "DEBUG: cache hit" >&2
  else
    echo "DEBUG: cache miss" >&2
  fi
  end_milliseconds="$(perl -MTime::HiRes=time -e 'printf "%.0f\n", time() * 1_000')"
  echo "DEBUG: time usage: $((end_milliseconds - start_milliseconds)) ms" >&2
fi
