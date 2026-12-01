#!/usr/bin/env bash
# team レイアウトを今のタブに適用して leader を起動し、役割の初期プロンプトを送る。
# reviewer / consultant は、leader が必要なときに起動して閉じる。worker は leader のサブエージェントが担う。
# layout.apply のペインには agent の名前を付けられないので、空のシェルペインを
# 作ってから herdr agent start で起動している。
set -euo pipefail

config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/herdr"
tab_id="${HERDR_ACTIVE_TAB_ID:?HERDR_ACTIVE_TAB_ID is not set}"
prompt_file="$config_dir/prompts/team-leader.md"

# agent の名前は起動中の agent の中で一意でなければならないので、タブ ID を付けて
# 複数のタブで起動しても衝突しないようにする
suffix="$(printf '%s' "$tab_id" | tr '[:upper:]' '[:lower:]' | tr -c 'a-z0-9' '-')"
name() { printf '%s-%s' "$1" "$suffix"; }

# layout.apply はタブを新しい ID で作り直すので、適用前のタブ ID ではペインを探せない。
# 応答に含まれるペインからラベルで leader を探す
pane="$(bash "$config_dir/scripts/apply-layout.sh" team | jq -r \
  'first(.. | objects | select(.label? == "leader" and has("pane_id")) | .pane_id) // empty')"
[ -n "$pane" ] || {
  echo "leader pane not found" >&2
  exit 1
}

# 作った直後のペインはシェルのプロンプトが出ておらず agent start が失敗するので、少し待って再試行する。
# フォルダの信頼確認などで承認待ちになると agent start は失敗を返すが、agent は起動して
# 名前も付いているので、名前が引けたら起動できたとみなす
start_leader() {
  local retry=$1 out
  shift
  for _ in $(seq 1 20); do
    out="$(herdr agent start "$(name leader)" --kind claude --pane "$pane" ${1+"$@"} 2>&1)" || true
    if herdr agent get "$(name leader)" >/dev/null 2>&1; then
      return 0
    fi
    # busy-only では、ペインがまだ空いていないとき以外は再試行しない。herdr は起動した
    # agent がすぐ終了しても既定の 30 秒の待ち時間が切れるまで待つので、毎回終了する
    # 起動を再試行すると、その待ち時間が試行の回数だけ重なる
    if [ "$retry" = busy-only ]; then
      case "$(jq -r '.error.code? // empty' <<<"$out" 2>/dev/null || true)" in
      agent_pane_busy | agent_pane_unavailable) ;;
      *) return 1 ;;
      esac
    fi
    sleep 0.5
  done
  return 1
}

# $PWD だけで判定しない。apply-layout.sh は HERDR_ACTIVE_PANE_CWD があればそれを leader のペインの cwd にする
leader_cwd="${HERDR_ACTIVE_PANE_CWD:-$PWD}"
started=false
# HEAD も確かめる。コミットのないリポジトリでは claude --worktree が起動しない
if [ "$(git -C "$leader_cwd" rev-parse --is-inside-work-tree 2>/dev/null)" = true ] &&
  git -C "$leader_cwd" rev-parse --verify -q HEAD >/dev/null; then
  # worktree の名前を claude に任せない。再試行で claude が 2 回起動すると、名前のない
  # worktree はそのたびに作られる。同じ名前なら既存の worktree が再利用される
  if start_leader busy-only -- --worktree "$(name leader)"; then
    started=true
  else
    # 信頼していないフォルダでは claude --worktree は信頼の確認を出さずに終了するので、
    # 確認を出せるふつうの起動に切り替える
    echo "notice: could not start the leader in a worktree; starting it on the main checkout this time" >&2
  fi
fi
$started || start_leader any || {
  echo "failed to start leader" >&2
  exit 1
}

# 承認待ちならユーザーが答えるまで待ってからプロンプトを送る
herdr agent wait "$(name leader)" --until idle --timeout 300000 >/dev/null

prompt="$(sed \
  -e "s/{{reviewer}}/$(name reviewer)/g" \
  -e "s/{{consultant}}/$(name consultant)/g" \
  "$prompt_file")"
herdr agent prompt "$(name leader)" "$prompt" >/dev/null
herdr agent focus "$(name leader)" >/dev/null
