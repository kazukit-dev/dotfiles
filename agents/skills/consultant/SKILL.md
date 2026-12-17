---
name: consultant
description: |-
  herdr か Rex で別のエージェント（Claude Code なら Codex、Codex なら Claude）を起動し、設計、計画、差分、原因の見立てにセカンドオピニオンをもらう。「Codex に相談して」「セカンドオピニオンが欲しい」と頼まれたときや、確信の持てない判断の前に使う。
metadata:
  author: kazukit
  version: 0.3.0
---

# Consultant

別のエージェントに見てもらい、自分では気づけない問題を拾う。決めるのは相談した側。

## 準備

`test "${HERDR_ENV:-}" = 1` が通れば herdr、`test -n "${REX_BLOCK:-}"` が通れば Rex で動かす。どちらも通らなければ、herdr と Rex の外だと伝えて止まる。

作業用のフォルダを作る。

```sh
dir=$(mktemp -d "${TMPDIR:-/tmp}/consult.XXXXXX"); echo "$dir"
```

シェルの変数は次の呼び出しに残らないので、表示した値を、後のコマンドに実際の値で書く。

## 手順

1. 相談を `$dir/request.md` に書く。目的、見せるもの（ファイルの場所や差分の取り方）、聞きたいこと。迷っている理由は書かない。反証を求めるときは、結論を主張として根拠の場所と一緒に書く
2. 相手を起動して意見を書かせ、終わるまで待つ。依頼はどちらも次の文にする

   > `$dir/request.md` を読み、指摘ごとに問題、根拠、提案を `$dir/opinion.md` に書く。リポジトリは変えない

   herdr:

   ```sh
   pane=$(herdr pane split --current --direction right --cwd "$PWD" --no-focus | jq -r .result.pane.pane_id)
   # Claude Code から呼んだとき
   peer=consult-codex; herdr agent start "$peer" --kind codex --pane "$pane" -- -m gpt-6.2-sol -c model_reasoning_effort=high
   # Codex から呼んだとき
   peer=consult-claude; herdr agent start "$peer" --kind claude --pane "$pane" -- --model opus --effort high
   herdr agent prompt "$peer" "<依頼>" --wait --timeout 1800000
   ```

   Rex では、相手が入力を受け付ける（`idle` を報告する）のを待ってから依頼を入力し、相手が作業を始めて終えるまで待つ。最後に出た状態が `blocked` なら、相手が承認を待っている。

   ```sh
   # Claude Code から呼んだとき
   block=$(rex split --focus=false --cwd "$PWD" --label consult-codex --json -- \
     codex -m gpt-6.2-sol -c model_reasoning_effort=high -s workspace-write --add-dir "$dir" | jq -r '.block_ids[0]')
   # Codex から呼んだとき
   block=$(rex split --focus=false --cwd "$PWD" --label consult-claude --json -- \
     claude --model opus --effort high --permission-mode acceptEdits --add-dir "$dir" | jq -r '.block_ids[0]')
   echo "$block"
   status() { rex block call -b "$block" program_status | jq -e "any(.records[]; .state == \"$1\")" >/dev/null; }
   until status idle; do sleep 2; done
   rex send -b "$block" "<依頼>"; sleep 1; rex send-key -b "$block" enter
   for _ in $(seq 30); do status working && break; sleep 1; done
   while status working; do sleep 5; done
   rex block call -b "$block" program_status | jq -r '[.records[].state] | join(" ")'
   ```

   待ったあとは、`opinion.md` が書かれたかを確かめる。なければ、herdr では `herdr agent get "$peer"` と `herdr agent read "$peer" --source recent-unwrapped --lines 400`、Rex では `rex capture -b "$block" --trim` で画面を見る。相手が承認や入力を待っていたら、代わりに答えず、ユーザーに伝えて止まる。

3. 根拠を自分で確かめられた指摘だけを採り、反映する
4. 相手を閉じる。herdr では `herdr pane close "$pane"`、Rex では `rex block close "$block"`

**報告:** 相談した内容、指摘ごとの採否と理由、反映したこと。
