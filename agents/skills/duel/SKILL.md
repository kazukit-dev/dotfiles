---
name: duel
description: |-
  herdr で別のエージェント（Claude Code なら Codex、Codex なら Claude）を起動し、同じ題目で案を出し合わせ、互いに批評させて、よいほうを採る。設計や、局所的な実装（関数やモジュール1つ）で使う。「duel して」「Codex と戦わせて」と頼まれたときにも使う。
metadata:
  author: kazukit
  version: 0.1.0
---

# Duel

同じ題目で2つのエージェントに独立に案を出させ、互いに批評させてから、呼んだ側が判定する。判定する側も案を出すので、相手の批評を必ず判定に使う。

## 準備

`test "${HERDR_ENV:-}" = 1` が通らなければ、herdr の外だと伝えて止まる。通れば、作業用のフォルダを作り、隣のペインで相手を起動する。

```sh
dir=$(mktemp -d "${TMPDIR:-/tmp}/duel.XXXXXX")
pane=$(herdr pane split --current --direction right --cwd "$PWD" --no-focus | jq -r .result.pane.pane_id)
# Claude Code から呼んだとき
peer=duel-codex; herdr agent start "$peer" --kind codex --pane "$pane" -- -m gpt-6.2-sol -c model_reasoning_effort=high
# Codex から呼んだとき
peer=duel-claude; herdr agent start "$peer" --kind claude --pane "$pane" -- --model opus --effort high
echo "$dir $pane $peer"
```

シェルの変数は次の呼び出しに残らないので、表示した `dir`、`pane`、`peer` の値を、後のコマンドに実際の値で書く。

## 手順

1. 題目を `$dir/topic.md` に書く。目的、制約、範囲、判定の基準（目的を満たすか、Simple か、標準や既存の書き方に沿っているか、壊れたときの影響と戻しやすさ）
2. 相手に案を書かせる。返事は待たない

   ```sh
   herdr agent prompt "$peer" "$dir/topic.md を読み、案を $dir/theirs.md に書く。実装の題目なら差分も案に書く。$dir のほかのファイルは読まず、リポジトリは変えない"
   ```

3. 相手の案を見ずに、同じ形で自分の案を `$dir/ours.md` に書き、相手を待つ（`herdr agent wait "$peer" --timeout 1800000`）
4. 互いに批評する。相手には `ours.md` を基準ごとに批評させて `$dir/critique-of-ours.md` に、自分は `theirs.md` を批評して `$dir/critique-of-theirs.md` に書く

   ```sh
   herdr agent prompt "$peer" "$dir/ours.md を $dir/topic.md の基準ごとに批評し、$dir/critique-of-ours.md に書く" --wait --timeout 1800000
   ```

5. 基準ごとに判定し、よいほうを採る。自分の案を採るなら、解消していない相手の指摘を書く。負けた案のよい点は、矛盾しないときだけ取り込む
6. `herdr pane close "$pane"` で相手を閉じ、採った案を進める。実装なら差分を当ててテストを通す

相手を待ったあとは、頼んだファイルが書かれたかを確かめてから次に進む。なければ `herdr agent get "$peer"` と `herdr agent read "$peer" --source recent-unwrapped --lines 400` で状態と出力を見る。

**報告:** 題目、2案の要約、批評の要点、基準ごとの判定、採った案と取り込んだ点。
