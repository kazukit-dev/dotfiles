#!/usr/bin/env bash
set -u

dir=$1

reset=$'\033[0m'
bold=$'\033[1m'
dim=$'\033[2m'
green=$'\033[32m'
yellow=$'\033[33m'
cyan=$'\033[36m'
magenta=$'\033[35m'
spinner=(⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏)
tick=0

width() {
  local s=$1 chars bytes
  chars=${#s}
  local LC_ALL=C
  bytes=${#s}
  echo $((chars + (bytes - chars) / 2))
}

ago() {
  local d=$(($(date +%s) - $1))
  if ((d < 60)); then
    echo "${d}秒前"
  elif ((d < 3600)); then
    echo "$((d / 60))分前"
  else
    echo "$((d / 3600))時間前"
  fi
}

blocked() {
  [ -f "$dir/$1.block" ] &&
    rex block call -b "$(cat "$dir/$1.block")" program_status 2>/dev/null |
    jq -e 'any(.records[]; .state == "blocked")' >/dev/null
}

rule() {
  local left=$1 mid=$2 right=$3 i line
  line=$left
  for i in 0 1 2 3 4; do
    line+=$(printf '─%.0s' $(seq $((widths[i] + 2))))
    ((i < 4)) && line+=$mid
  done
  printf '%s%s%s%s\033[K\n' "$dim" "$line" "$right" "$reset"
}

render() {
  local rows=() states=() md name task stage waiting updated state
  local working=0 waiting_count=0 done_count=0
  local names
  if [ -f "$dir/order" ]; then
    names=$(cat "$dir/order")
  else
    names=$(ls -tr "$dir" | sed -n 's/\.md$//p')
  fi
  for name in $names; do
    md=$dir/$name.md
    [ -e "$md" ] || continue
    task=$(head -n 1 "$md" | sed 's/^#* *//')
    stage=起動中
    waiting=
    state=starting
    updated=$(date -r "$md" +%s)
    if [ -f "$dir/$name.status" ]; then
      stage=$(sed -n 1p "$dir/$name.status")
      waiting=$(sed -n 2p "$dir/$name.status" | cut -f1)
      local more
      more=$(($(sed -n '3,$p' "$dir/$name.status" | grep -c .)))
      ((more > 0)) && waiting+=" ほか${more}件"
      updated=$(date -r "$dir/$name.status" +%s)
      state=working
    fi
    if [ -f "$dir/$name.result" ]; then
      stage=完了
      waiting=$(head -n 1 "$dir/$name.result")
      updated=$(date -r "$dir/$name.result" +%s)
      state=done
    elif [ -n "$waiting" ]; then
      state=waiting
    elif blocked "$name"; then
      waiting=承認か入力
      state=waiting
    fi
    case $state in
    working | starting) working=$((working + 1)) ;;
    waiting) waiting_count=$((waiting_count + 1)) ;;
    done) done_count=$((done_count + 1)) ;;
    esac
    rows+=("$name	${task:-$name}	${stage:--}	${waiting:--}	$(ago "$updated")")
    states+=("$state")
  done

  local header="担当	タスク	現在の工程	待っているもの	最終更新"
  widths=(0 0 0 0 0)
  local row i w cols
  for row in "$header" "${rows[@]}"; do
    IFS=$'\t' read -r -a cols <<<"$row"
    for i in 0 1 2 3 4; do
      w=$(width "${cols[i]:-}")
      ((i == 0)) && w=$((w + 2))
      ((w > widths[i])) && widths[i]=$w
    done
  done

  local spin=${spinner[tick % ${#spinner[@]}]}
  tick=$((tick + 1))

  printf '\033[H'
  printf ' %s%s◆ orchestrator%s  %s%d agents%s  %s%s %d working%s  %s◐ %d waiting%s  %s✓ %d done%s  %s%s%s\033[K\n' \
    "$bold" "$magenta" "$reset" \
    "$dim" "${#rows[@]}" "$reset" \
    "$cyan" "$spin" "$working" "$reset" \
    "$yellow" "$waiting_count" "$reset" \
    "$green" "$done_count" "$reset" \
    "$dim" "$(date +%H:%M:%S)" "$reset"

  rule ' ╭' '┬' '╮'
  IFS=$'\t' read -r -a cols <<<"$header"
  printf ' %s│%s' "$dim" "$reset"
  for i in 0 1 2 3 4; do
    w=$(width "${cols[i]}")
    printf ' %s%s%s%*s %s│%s' "$bold" "${cols[i]}" "$reset" $((widths[i] - w)) '' "$dim" "$reset"
  done
  printf '\033[K\n'
  rule ' ├' '┼' '┤'

  local n icon color text pad
  for n in "${!rows[@]}"; do
    IFS=$'\t' read -r -a cols <<<"${rows[n]}"
    case ${states[n]} in
    starting) icon=○ color=$dim ;;
    working) icon=$spin color=$cyan ;;
    waiting) icon=◐ color=$yellow ;;
    done) icon=✓ color=$green ;;
    esac
    printf ' %s│%s' "$dim" "$reset"
    for i in 0 1 2 3 4; do
      text=${cols[i]:-}
      pad=$((widths[i] - $(width "$text")))
      case $i in
      0) printf ' %s%s%s %s%s%s%*s' "$color" "$icon" "$reset" "$bold" "$text" "$reset" $((pad - 2)) '' ;;
      2) printf ' %s%s%s%*s' "$color" "$text" "$reset" "$pad" '' ;;
      3) if [ "${states[n]}" = waiting ]; then
        printf ' %s%s%s%s%*s' "$bold" "$yellow" "$text" "$reset" "$pad" ''
      elif [ "$text" = - ]; then
        printf ' %s%s%s%*s' "$dim" "$text" "$reset" "$pad" ''
      else
        printf ' %s%*s' "$text" "$pad" ''
      fi ;;
      4) printf ' %s%s%s%*s' "$dim" "$text" "$reset" "$pad" '' ;;
      *) printf ' %s%*s' "$text" "$pad" '' ;;
      esac
      printf ' %s│%s' "$dim" "$reset"
    done
    printf '\033[K\n'
  done
  if ((${#rows[@]} == 0)); then
    local total=$((widths[0] + widths[1] + widths[2] + widths[3] + widths[4] + 12))
    local msg="エージェントの起動を待っています"
    printf ' %s│%s %s%s%s%*s %s│%s\033[K\n' "$dim" "$reset" "$dim" "$msg" "$reset" $((total - $(width "$msg"))) '' "$dim" "$reset"
  fi
  rule ' ╰' '┴' '╯'
  printf '\033[J'
}

printf '\033[?25l\033[?7l\033[2J'
trap 'printf "\033[?25h\033[?7h"; exit' INT TERM EXIT
while :; do
  render
  sleep 1
done
