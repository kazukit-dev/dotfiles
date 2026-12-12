---
name: duel
description: |-
  herdr か Rex で別のエージェント（Claude Code なら Codex、Codex なら Claude）を起動し、同じ題目で案を出し合わせ、互いに批評させて、よいほうを採る。設計や、局所的な実装（関数やモジュール1つ）で使う。「duel して」「Codex と戦わせて」と頼まれたときにも使う。
metadata:
  author: kazukit
  version: 0.2.0
---

# Duel

同じ題目で2つのエージェントに独立に案を出させ、互いに批評させてから、呼んだ側が判定する。判定する側も案を出すので、相手の批評を必ず判定に使う。

## 準備

`test "${HERDR_ENV:-}" = 1` が通れば herdr、`test -n "${REX_BLOCK:-}"` が通れば Rex で動かす。どちらも通らなければ、herdr と Rex の外だと伝えて止まる。

作業用のフォルダを作る。

```sh
dir=$(mktemp -d "${TMPDIR:-/tmp}/duel.XXXXXX"); echo "$dir"
```

herdr では、隣のペインで相手を起動しておく。

```sh
pane=$(herdr pane split --current --direction right --cwd "$PWD" --no-focus | jq -r .result.pane.pane_id)
# Claude Code から呼んだとき
peer=duel-codex; herdr agent start "$peer" --kind codex --pane "$pane" -- -m gpt-6.2-sol -c model_reasoning_effort=high
# Codex から呼んだとき
peer=duel-claude; herdr agent start "$peer" --kind claude --pane "$pane" -- --model opus --effort high
echo "$pane $peer"
```

シェルの変数は次の呼び出しに残らないので、表示した値を、後のコマンドに実際の値で書く。

## 相手に頼む

手順の「頼む」は、次の形で送る。`<依頼>` は手順に書いた文。

herdr:

```sh
herdr agent prompt "$peer" "<依頼>"
herdr agent wait "$peer" --timeout 1800000
```

Rex では、頼むたびに隣のペインで相手を起動し、終わったら閉じる。

```sh
# Claude Code から呼んだとき
block=$(rex split --focus=false --cwd "$PWD" --label duel-codex --keep-open --json -- \
  codex exec -m gpt-6.2-sol -c model_reasoning_effort=high -s workspace-write --add-dir "$dir" "<依頼>" | jq -r '.block_ids[0]')
# Codex から呼んだとき
block=$(rex split --focus=false --cwd "$PWD" --label duel-claude --keep-open --json -- \
  claude -p --model opus --effort high --permission-mode acceptEdits --add-dir "$dir" "<依頼>" | jq -r '.block_ids[0]')
echo "$block"
rex wait "$block" --for 30m
rex block close "$block"
```

待ったあとは、頼んだファイルが書かれたかを確かめてから次に進む。なければ、herdr では `herdr agent get "$peer"` と `herdr agent read "$peer" --source recent-unwrapped --lines 400`、Rex では閉じる前に `rex capture -b "$block" --trim` で出力を見る。

## 手順

1. 題目を `$dir/topic.md` に書く。目的、制約、範囲、判定の基準（目的を満たすか、Simple か、標準や既存の書き方に沿っているか、壊れたときの影響と戻しやすさ）
2. 相手に案を頼む。待つのは手順3のあと

   > `$dir/topic.md` を読み、案を `$dir/theirs.md` に書く。実装の題目なら差分も案に書く。`$dir` のほかのファイルは読まず、リポジトリは変えない

3. 相手の案を見ずに、同じ形で自分の案を `$dir/ours.md` に書き、相手を待つ
4. 互いに批評する。自分は `theirs.md` を批評して `$dir/critique-of-theirs.md` に書く。相手には次を頼む

   > `$dir/ours.md` を `$dir/topic.md` の基準ごとに批評し、`$dir/critique-of-ours.md` に書く。リポジトリは変えない

5. 基準ごとに判定し、よいほうを採る。自分の案を採るなら、解消していない相手の指摘を書く。負けた案のよい点は、矛盾しないときだけ取り込む
6. herdr では `herdr pane close "$pane"` で相手を閉じる。採った案を進める。実装なら差分を当ててテストを通す

**報告:** 題目、2案の要約、批評の要点、基準ごとの判定、採った案と取り込んだ点。
