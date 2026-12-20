---
name: orchestrator
description: |-
  Rex で、頼まれた仕事ごとに新しいタブを開いて Claude Code を worktree で起動する。kazuki-mode で実装と PR の作成まで進めさせ、終わったタブを閉じる。自分は窓口になり、実装はしない。「オーケストレートして」「タブで並列に進めて」「エージェントに任せて」と頼まれたときに使う。
metadata:
  author: kazukit
  version: 0.1.0
---

# Orchestrator

仲介役はユーザーの窓口になる。仕事をエージェントに渡し、進み具合と結果を伝える。コードは読んでも書かない。

## 準備

`test -n "${REX_BLOCK:-}"` が通らなければ、Rex の外だと伝えて止まる。

作業用のフォルダを作る。

```sh
dir=$(mktemp -d "${TMPDIR:-/tmp}/orchestrator.XXXXXX"); echo "$dir"
```

シェルの変数は次の呼び出しに残らないので、表示した値を、後のコマンドに実際の値で書く。

## 手順

1. 頼まれた仕事を、1つの PR になる単位に分ける。触るファイルが重なる仕事は分けない。仕事ごとに英小文字とハイフンの名前を付ける
2. 仕事ごとに `$dir/<name>.md` に依頼を書く。1行目は `# <タスク名>` にし、目的、範囲、完了の条件、ユーザーから聞いた前提を続ける
3. 仕事ごとにタブを開いてエージェントを起動する

   ```sh
   rex run --focus=false --cwd "$PWD" --label <name> --json -- \
     claude --worktree <name> --permission-mode auto --add-dir "$dir" \
     "/kazuki-mode $dir/<name>.md の作業をし、PR を作るまで進める。工程が変わるたびに、1行目に現在の工程、2行目から先に人間に求める判断を1件1行で書いて $dir/<name>.status を上書きする。判断の行は、判断、タブ、答えるのに要る背景（なぜ決める必要があるか、選択肢、推奨とその理由）の順に書く。判断を待つあいだも進められる作業は進める。判断への答えはこのセッションへの入力で届くので、受けたらその行を消す。終わったら PR の URL か、止まった理由を $dir/<name>.result に書く"
   ```

   出力の `block_ids[0]` を `$dir/<name>.block` に書き、`<name>` を `$dir/order` の末尾に足す。`window_id` と `block_ids[0]` を控え、名前と一緒にユーザーに伝える

   エージェントの下の 2 割に、全員の状況表を開く。`<skill_dir>` は、読み込んだこの SKILL.md があるフォルダの絶対パス

   ```sh
   rex run -b <block_id> --split=below --ratio 20 --focus=false --label board -- bash <skill_dir>/board.sh "$dir"
   ```

4. 待つ。Claude Code では Bash の `run_in_background` で待ち、そのあいだもユーザーの話を受ける

   ```sh
   block=<block_id>
   status() { rex block call -b "$block" program_status | jq -e "any(.records[]; .state == \"$1\")" >/dev/null; }
   for _ in $(seq 60); do status working && break; sleep 2; done
   until test -f <dir>/<name>.result || status blocked || ! status working; do sleep 10; done
   rex block call -b "$block" program_status | jq -r '[.records[].state] | join(" ")'
   ```

5. 待ち終えたら `$dir/<name>.result` を読む。なければ `rex capture -b "$block" --trim` で画面を見る。エージェントが承認や質問を待っていたら、代わりに答えず、名前とタブをユーザーに伝える。ユーザーは判断に `/answer <番号> <答え>` で答え、それがエージェントに届く。そのほかの答えを渡すときは `rex send -b "$block" "<答え>"; sleep 1; rex send-key -b "$block" enter`
6. 不要になったタブを閉じる。PR ができて結果を伝えたあとか、ユーザーが取りやめたとき。取りやめたときは `$dir/<name>.result` に `取りやめ` と書く

   ```sh
   rex window close <window_id>
   git worktree remove .claude/worktrees/<name>
   ```

   コミットしていない変更が残っていて `git worktree remove` が失敗したら、消さずにユーザーに伝える

**報告:** 仕事ごとに、名前、PR の URL（なければ止まった理由）、閉じたかどうか。
