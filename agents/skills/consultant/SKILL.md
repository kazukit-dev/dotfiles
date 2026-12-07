---
name: consultant
description: |-
  herdr で別のエージェント（Claude Code なら Codex、Codex なら Claude）を起動し、設計、計画、差分、原因の見立てにセカンドオピニオンをもらう。「Codex に相談して」「セカンドオピニオンが欲しい」と頼まれたときや、確信の持てない判断の前に使う。
metadata:
  author: kazukit
  version: 0.1.0
---

# Consultant

別のエージェントに見てもらい、自分では気づけない問題を拾う。決めるのは相談した側。

## 準備

`test "${HERDR_ENV:-}" = 1` が通らなければ、herdr の外だと伝えて止まる。通れば、作業用のフォルダを作り、隣のペインで相手を起動する。

```sh
dir=$(mktemp -d "${TMPDIR:-/tmp}/consult.XXXXXX")
pane=$(herdr pane split --current --direction right --cwd "$PWD" --no-focus | jq -r .result.pane.pane_id)
# Claude Code から呼んだとき
peer=consult-codex; herdr agent start "$peer" --kind codex --pane "$pane" -- -m gpt-6.2-sol -c model_reasoning_effort=high
# Codex から呼んだとき
peer=consult-claude; herdr agent start "$peer" --kind claude --pane "$pane" -- --model opus --effort high
echo "$dir $pane $peer"
```

シェルの変数は次の呼び出しに残らないので、表示した `dir`、`pane`、`peer` の値を、後のコマンドに実際の値で書く。

## 手順

1. 相談を `$dir/request.md` に書く。目的、見せるもの（ファイルの場所や差分の取り方）、聞きたいこと。迷っている理由は書かない。反証を求めるときは、結論を主張として根拠の場所と一緒に書く
2. 意見を書かせる

   ```sh
   herdr agent prompt "$peer" "$dir/request.md を読み、指摘ごとに問題、根拠、提案を $dir/opinion.md に書く。リポジトリは変えない" --wait --timeout 1800000
   ```

3. 根拠を自分で確かめられた指摘だけを採り、反映する
4. `herdr pane close "$pane"` で相手を閉じる

相手を待ったあとは、頼んだファイルが書かれたかを確かめてから次に進む。なければ `herdr agent get "$peer"` と `herdr agent read "$peer" --source recent-unwrapped --lines 400` で状態と出力を見る。

**報告:** 相談した内容、指摘ごとの採否と理由、反映したこと。
