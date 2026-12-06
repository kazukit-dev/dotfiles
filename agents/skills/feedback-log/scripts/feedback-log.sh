#!/usr/bin/env bash
set -euo pipefail

log="${FEEDBACK_LOG:-$HOME/.local/state/agent-feedback/feedback.jsonl}"
artifacts="code test comment doc commit-message pr report config other"

usage() {
  cat >&2 <<'EOF'
usage:
  feedback-log.sh feedback --artifact <kind> --said <text> --rule <text> --class <kebab-case> [--project <name>]
  feedback-log.sh resolution --class <kebab-case> --fix <text>
  feedback-log.sh classes
EOF
  exit 2
}

fail() {
  echo "$1" >&2
  exit 2
}

project_name() {
  local url
  if url=$(git remote get-url origin 2>/dev/null); then
    url=${url%.git}
    echo "${url#*github.com[:/]}"
  else
    pwd
  fi
}

append() {
  mkdir -p "$(dirname "$log")"
  echo "$1" >>"$log"
}

cmd=${1:-}
[ -n "$cmd" ] || usage
shift

artifact="" said="" rule="" class="" project="" fix=""
while [ $# -gt 0 ]; do
  [ $# -ge 2 ] || usage
  case $1 in
  --artifact) artifact=$2 ;;
  --said) said=$2 ;;
  --rule) rule=$2 ;;
  --class) class=$2 ;;
  --project) project=$2 ;;
  --fix) fix=$2 ;;
  *) usage ;;
  esac
  shift 2
done

check_class() {
  [[ $class =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]] || fail "class must be kebab-case: $class"
}

case $cmd in
feedback)
  [ -n "$artifact" ] && [ -n "$said" ] && [ -n "$rule" ] && [ -n "$class" ] || usage
  check_class
  [[ " $artifacts " == *" $artifact "* ]] || fail "artifact must be one of: $artifacts"
  append "$(jq -cn \
    --arg date "$(date +%F)" \
    --arg project "${project:-$(project_name)}" \
    --arg artifact "$artifact" \
    --arg said "$said" \
    --arg rule "$rule" \
    --arg class "$class" \
    '{type: "feedback", $date, $project, $artifact, $said, $rule, $class}')"
  ;;
resolution)
  [ -n "$class" ] && [ -n "$fix" ] || usage
  check_class
  append "$(jq -cn \
    --arg date "$(date +%F)" \
    --arg class "$class" \
    --arg fix "$fix" \
    '{type: "resolution", $date, $class, $fix}')"
  ;;
classes)
  printf 'open\ttotal\tstatus\tclass\n'
  [ -s "$log" ] || exit 0
  jq -rs '
    group_by(.class)[]
    | to_entries as $rows
    | ([$rows[] | select(.value.type == "resolution") | .key] | max) as $last
    | [$rows[] | select(.value.type == "feedback")] as $feedback
    | [
        ([$feedback[] | select($last == null or .key > $last)] | length),
        ($feedback | length),
        (if $last == null then "-" else "resolved" end),
        $rows[0].value.class
      ]
    | @tsv
  ' "$log" | sort -t $'\t' -k1,1rn
  ;;
*) usage ;;
esac
