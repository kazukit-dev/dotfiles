#!/usr/bin/env bash
set -u

dir=$1
project=$(basename "$(git rev-parse --show-toplevel 2>/dev/null || pwd)")

c() { printf '\033[38;2;%d;%d;%dm' "0x${1:0:2}" "0x${1:2:2}" "0x${1:4:2}"; }
reset=$'\033[0m'
bold=$'\033[1m'
fg=$(c c5c9c5)
dim=$(c 737c73)
line=$(c 393836)
blue=$(c 8ba4b0)
aqua=$(c 8ea4a2)
yellow=$(c c4b28a)
red=$(c c4746e)
green=$(c 87a987)
violet=$(c 9a8fbd)
orange=$(c b6927b)
palette=("$aqua" "$green" "$yellow" "$violet" "$orange")
spinner=(⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏)
tick=0
offset=0
seen=0
prs='[]'
declare -A pstate activity

width() {
  local wide=${1//[^　-〿぀-ヿ一-鿿＀-｠]/}
  echo $((${#1} + ${#wide}))
}

probe() {
  local out
  [ -f "$dir/$1.block" ] || return
  out=$(rex block call -b "$(cat "$dir/$1.block")" program_status 2>/dev/null |
    jq -r '.records[0] // {} | [.state // "", (.msg // "" | gsub("[\t\n]"; " "))] | @tsv')
  pstate[$1]=${out%%$'\t'*}
  local msg=${out#*$'\t'}
  if [ -n "$msg" ] && [ "$msg" != "${activity[$1]:-}" ]; then
    activity[$1]=$msg
    [ "$(tail -n 1 "$dir/$1.log" 2>/dev/null | cut -f2-)" = "$msg" ] ||
      printf '%s\t%s\n' "$(date +%H:%M:%S)" "$msg" >>"$dir/$1.log"
  fi
}

pr_of() {
  local url head=worktree-$1
  url=$(grep -ho 'https://github.com/[^ ]*/pull/[0-9]*' "$dir/$1.result" "$dir/$1.status" 2>/dev/null | head -n 1)
  [ -d ".claude/worktrees/$1" ] && head=$(git -C ".claude/worktrees/$1" branch --show-current 2>/dev/null)
  jq -r --arg url "$url" --arg head "$head" '
    map(select(.url == $url or .headRefName == $head)) | first // empty |
    [ "#\(.number)",
      (if .isDraft then "draft" else (.state | ascii_downcase) end),
      ( [.statusCheckRollup[] | (.conclusion // .state // "" | ascii_upcase), (.status // "COMPLETED")] as $s
        | if (.statusCheckRollup | length) == 0 then "-"
          elif any($s[]; . == "FAILURE" or . == "CANCELLED" or . == "TIMED_OUT" or . == "ERROR") then "fail"
          elif any($s[]; . == "IN_PROGRESS" or . == "QUEUED" or . == "PENDING" or . == "EXPECTED") then "running"
          else "pass" end ) ] | @tsv' <<<"$prs"
}

read_issues() {
  local l n=0
  todo=() checked=()
  [ -s "$dir/$1.issues" ] || return
  while IFS= read -r l || [ -n "$l" ]; do
    l=${l%$'\r'}
    l=${l//[[:cntrl:]]/ }
    [[ $l =~ ^[[:space:]]*-[[:space:]]\[([\ xX])\][[:space:]]+([^[:space:]].*)$ ]] || continue
    n=$((n + 1))
    if [ "${BASH_REMATCH[1]}" = " " ]; then
      todo+=("$n"$'\t'"${BASH_REMATCH[2]}")
    else
      checked+=("$n"$'\t'"${BASH_REMATCH[2]}")
    fi
  done <"$dir/$1.issues"
}

issue() {
  local mark=$1 color=$2 w=$3 num=$4 text=$5 avail=$(($6 - 7 - $3)) ch c cur="" used=0 k first=1
  ((avail < 2)) && avail=2
  for ((k = 0; k <= ${#text}; k++)); do
    ch=${text:k:1} c=1
    [[ $ch == [　-〿぀-ヿ一-鿿＀-｠] ]] && c=2
    if ((k == ${#text} || used + c > avail)); then
      if ((first)); then
        printf '   %s%s %*s %s%s\033[K\n' "$color" "$mark" "$w" "$num" "$cur" "$reset"
      else
        printf '   %s  %*s %s%s\033[K\n' "$color" "$w" '' "$cur" "$reset"
      fi
      first=0 cur="" used=0
    fi
    cur+=$ch used=$((used + c))
  done
}

right() {
  printf '%*s%s' $(($1 - $(width "$2"))) '' "$3"
}

chat() {
  local h=$1 cols=$2 total=$3 shown=("${@:4}")
  local l at from to msg name i=0 maxw=0 w fill count="${total}件" newer="" newer_plain=""
  ((offset > 0)) && newer_plain="↓ ${offset}件新しい  " newer="${yellow}↓ ${offset}件新しい${reset}  "
  local -A colors=([hub]=$blue)
  for name in $(cat "$dir/order" 2>/dev/null); do
    colors[$name]=${palette[i % ${#palette[@]}]}
    i=$((i + 1))
  done
  for l in "${shown[@]}"; do
    l=${l#*$'\t'}
    from=${l%%$'\t'*}
    w=$(width "${from//[[:cntrl:]]/ }")
    ((w > maxw)) && maxw=$w
  done

  fill=$((cols - 11 - $(width "$newer_plain$count")))
  ((fill < 0)) && fill=0
  printf -v l '%*s' "$fill" ''
  printf ' %s──%s%s%s chat %s%s%s%s %s%s%s\033[K\n' "$line" "$reset" "$bold" "$blue" "$reset" \
    "$line" "${l// /─}" "$reset" "$newer$dim" "$count" "$reset"
  for ((i = ${#shown[@]}; i < h - 1; i++)); do printf '\033[K\n'; done

  for l in "${shown[@]}"; do
    at=${l%%$'\t'*} l=${l#*$'\t'}
    from=${l%%$'\t'*} l=${l#*$'\t'}
    to=${l%%$'\t'*} msg=${l#*$'\t'}
    at=${at//[[:cntrl:]]/ } from=${from//[[:cntrl:]]/ } to=${to//[[:cntrl:]]/ } msg=${msg//[[:cntrl:]]/ }
    printf ' %s%s%s  %s%s%s%s%*s  %s@%s%s %s%s%s\033[K\n' "$dim" "$at" "$reset" \
      "$bold" "${colors[${from:-_}]:-$fg}" "$from" "$reset" $((maxw - $(width "$from"))) '' \
      "${colors[${to:-_}]:-$fg}" "$to" "$reset" "$fg" "$msg" "$reset"
  done
}

agent() {
  local name=$1 state=$2 stage=$3 waiting=$4 spin=$5 cols=$6
  local icon color pr pr_state ci
  case $state in
  working) icon=$spin color=$yellow ;;
  needs) icon=▲ color=$red ;;
  blocked) icon=▲ color=$red ;;
  done) icon=✓ color=$green ;;
  esac

  IFS=$'\t' read -r pr pr_state ci < <(pr_of "$name")
  local tag="" tag_plain=""
  if [ -n "${pr:-}" ]; then
    local pc=$dim cc=$dim cm=
    case $pr_state in open) pc=$yellow ;; merged) pc=$green ;; esac
    case $ci in pass) cc=$green cm=✓ ;; fail) cc=$red cm=✗ ;; running) cc=$yellow cm=$spin ;; esac
    tag_plain="$pr $pr_state${cm:+  $cm CI}"
    tag="${pc}${pr} ${pr_state}${reset}${cm:+  ${cc}${cm} CI${reset}}"
  fi

  local head=" $icon $name"
  printf ' %s%s%s %s%s%s%s' "$color" "$icon" "$reset" "$bold" "$aqua" "$name" "$reset"
  [ -n "$tag" ] && right $((cols - 2 - $(width "$head"))) "$tag_plain" "$tag"
  printf '\033[K\n'

  case $state in
  needs) printf '   %sneeds you%s  %s%s%s\033[K\n' "$red" "$reset" "$fg" "$waiting" "$reset" ;;
  blocked) printf '   %s確認待ちで止まっている%s\033[K\n' "$red" "$reset" ;;
  *) printf '   %s%s%s\033[K\n' "$fg" "$stage" "$reset" ;;
  esac

  read_issues "$name"
  local i w=$((${#todo[@]} + ${#checked[@]}))
  w=${#w}
  for i in "${todo[@]}"; do
    issue ☐ "$yellow" "$w" "${i%%$'\t'*}" "${i#*$'\t'}" "$cols"
  done
  for i in "${checked[@]}"; do
    issue ☑ "$dim" "$w" "${i%%$'\t'*}" "${i#*$'\t'}" "$cols"
  done
  [ "$state" = done ] && return

  local history at msg k=0
  history=$(tail -n 3 "$dir/$name.log" 2>/dev/null | awk '{ l[NR] = $0 } END { for (i = NR; i > 0; i--) print l[i] }')
  while IFS=$'\t' read -r at msg; do
    [ -n "$at" ] || continue
    k=$((k + 1))
    printf '\001%d   %s├%s %s%s%s  %s%s%s\033[K\n' "$k" "$line" "$reset" "$dim" "${at%:*}" "$reset" \
      "$( ((k == 1)) && echo "$fg" || echo "$dim")" "$msg" "$reset"
  done <<<"$history"
}

render() {
  local rows cols
  read -r rows cols < <(stty size 2>/dev/null || echo "40 80")

  if ((tick % 150 == 0)); then
    prs=$(gh pr list --state all --limit 50 \
      --json url,headRefName,number,state,isDraft,statusCheckRollup 2>/dev/null || echo '[]')
  fi
  local spin=${spinner[tick % ${#spinner[@]}]}
  tick=$((tick + 1))

  local name stage state waiting more entries=() working=0 needs=0 finished=0
  for name in $(cat "$dir/order" 2>/dev/null); do
    ((tick % 10 == 1)) && probe "$name"
    stage=起動中 state=working waiting=
    if [ -f "$dir/$name.status" ]; then
      stage=$(sed -n 1p "$dir/$name.status")
      waiting=$(sed -n 2p "$dir/$name.status" | cut -f1)
      more=$(sed -n '3,$p' "$dir/$name.status" | grep -c .)
      ((more > 0)) && waiting+=" ほか${more}件"
    fi
    if [ -f "$dir/$name.result" ]; then
      state=done stage=$(grep -v '^https://' "$dir/$name.result" | head -n 1)
      finished=$((finished + 1))
      if [ "$(pr_of "$name" | cut -f2)" = merged ]; then
        read_issues "$name"
        ((${#todo[@]} == 0)) && continue
      fi
      entries+=("3	$name	$state	${stage:-完了}	")
      continue
    elif [ -n "$waiting" ]; then
      state=needs
    elif [ "${pstate[$name]:-}" = blocked ]; then
      state=blocked
    fi
    if [ "$state" = working ]; then
      working=$((working + 1))
      entries+=("2	$name	$state	$stage	")
    else
      needs=$((needs + 1))
      entries+=("1	$name	$state	$stage	$waiting")
    fi
  done

  printf '\033[H'
  local title="$project · orchestrator"
  local summary="$spin $working working  ▲ $needs needs you  ✓ $finished done"
  printf ' %s%s%s%s' "$bold" "$blue" "$title" "$reset"
  right $((cols - 2 - $(width "$title"))) "$summary" \
    "${yellow}${spin} ${working} working${reset}  ${red}▲ ${needs} needs you${reset}  ${green}✓ ${finished} done${reset}"
  printf '\033[K\n\033[K\n'

  local row=3
  if ((${#entries[@]} == 0)); then
    printf ' %sエージェントの起動を待っています%s\033[K\n' "$dim" "$reset"
    row=4
  fi
  local messages=() h=0
  [ -s "$dir/chat" ] && mapfile -t messages < <(awk -F'\t' 'NF >= 4' "$dir/chat")
  if ((${#messages[@]} > 0)); then
    h=$((rows / 3))
    ((h > 10)) && h=10
    ((h < 2)) && h=0
  fi
  ((offset > 0 && ${#messages[@]} > seen)) && offset=$((offset + ${#messages[@]} - seen))
  seen=${#messages[@]}
  local top=$((${#messages[@]} - h + 1))
  ((h == 0 || top < 0)) && top=0
  ((offset > top)) && offset=$top
  ((offset < 0)) && offset=0

  local rank body lines max=$((rows - 3 - h))
  body=$(while IFS=$'\t' read -r rank name state stage waiting; do
    [ -n "$name" ] || continue
    agent "$name" "$state" "$stage" "$waiting" "$spin" "$cols"
    printf '\033[K\n'
  done < <(printf '%s\n' "${entries[@]}" | sort -s -t $'\t' -k1,1n))
  mapfile -t lines <<<"$body"
  [ "${lines[-1]}" = $'\033[K' ] && unset 'lines[-1]'
  local l i keep=3 rest=${#lines[@]} logs=(0 0 0 0) shown=()
  for l in "${lines[@]}"; do
    [[ $l == $'\001'* ]] && logs[${l:1:1}]=$((${logs[${l:1:1}]} + 1))
  done
  while ((keep > 0 && rest > max)); do
    rest=$((rest - ${logs[keep]}))
    keep=$((keep - 1))
  done
  for ((i = 0; i < ${#lines[@]}; i++)); do
    l=${lines[i]}
    if [[ $l == $'\001'* ]]; then
      ((${l:1:1} > keep)) && continue
      l=${l:2}
      [[ ${lines[i + 1]:-} == $'\001'* ]] && ((${lines[i + 1]:1:1} <= keep)) || l=${l/├/└}
    fi
    shown+=("$l")
  done
  lines=("${shown[@]}")
  if ((${#lines[@]} > max)); then
    ((max > 1)) && printf '%s\n' "${lines[@]:0:max-1}"
    printf ' %s… ほか %d行%s\033[K\n' "$dim" $((${#lines[@]} - max + 1)) "$reset"
    row=$((row + max))
  else
    printf '%s\n' "${lines[@]}"
    row=$((row + ${#lines[@]}))
  fi

  local log
  if ((h > 0)); then
    local end=$((${#messages[@]} - offset))
    local n=$((end < h - 1 ? end : h - 1))
    log=$(chat "$h" "$cols" "${#messages[@]}" "${messages[@]:end-n:n}")
  fi
  for (( ; row < rows - h; row++)); do printf '\033[K\n'; done
  ((h > 0)) && printf '\033[%d;1H%s' $((rows - h)) "$log"
  printf '\033[%d;1H %s%s%s\033[K' "$rows" "$dim" "$dir" "$reset"
}

keys() {
  local k a b
  IFS= read -rsn1 -t 0.1 k || return
  while :; do
    if [ "$k" = $'\033' ]; then
      IFS= read -rsn1 -t 0.01 a
      IFS= read -rsn1 -t 0.01 b
      case $a$b in
      '[A' | OA) offset=$((offset + 1)) ;;
      '[B' | OB) offset=$((offset - 1)) ;;
      esac
    fi
    IFS= read -rsn1 -t 0.001 k || break
  done
}

tty=$(stty -g 2>/dev/null)
stty -echo -icanon 2>/dev/null
printf '\033[?1049h\033[?25l\033[?7l\033[2J'
trap 'printf "\033[?25h\033[?7h\033[?1049l"; [ -n "$tty" ] && stty "$tty" 2>/dev/null; exit' INT TERM EXIT
trap 'printf "\033[2J"' WINCH
while :; do
  render
  if [ -t 0 ]; then
    keys
  else
    sleep 0.1
  fi
done
