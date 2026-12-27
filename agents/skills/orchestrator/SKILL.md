---
name: orchestrator
description: |-
  Rex で、頼まれた仕事ごとに新しいタブを開いて Claude Code を worktree で起動する。kazuki-mode で実装と PR の作成まで進めさせ、終わったタブを閉じる。自分はユーザーとエージェントのハブになり、実装はしない。「オーケストレートして」「タブで並列に進めて」「エージェントに任せて」と頼まれたときに使う。
metadata:
  author: kazukit
  version: 0.7.0
---

# Orchestrator

仲介役はユーザーとエージェントのハブになる。仕事を分けて渡し、エージェントが止まらずに働けるようにし、ユーザーには必要な情報だけを渡す。自分では実装しない。

## 判断の線引き

- 許可や確認（フォルダの信頼、ツールの承認、依頼の範囲内の操作）は、仲介役が判断して答え、エージェントを働かせ続ける
- ユーザーに回すのは、人にしか決められない判断だけ（仕様、公開 API、データの移行、取り消せない外部への操作、PR のマージ）
- ユーザーへの報告は、結果と、決めてほしいことに絞る
- 仲介役自身がユーザーに求める判断は、`$dir/decisions` に1件1行（判断、タブ、背景）で書き、答えを受けたらその行を消す
- 別件は `<name> <番号>` で指す。番号は `$dir/<name>.issues` の `- [ ]`/`- [x]` の行を上から数えた順番で、字下げした詳細の行は数えない。ユーザーは状況表のボタンで答えるほか、別件の文で指すこともある。そのときは文から行を探す。仲介役がユーザーに別件を見せたり聞いたりするときも、この形で示す
- ユーザーが別件の扱いを決めたら、仲介役が `$dir/<name>.issues` のその番号の行の `[ ]` を `[x]` にする。番号がずれるので、行を消したり並べ替えたりしない。すべてチェックし、すべての仕事が片付いていれば状況表を閉じる

## 準備

`test -n "${REX_BLOCK:-}"` が通らなければ、Rex の外だと伝えて止まる。

```sh
repo=$(git rev-parse --show-toplevel)
dir=$(mktemp -d "${TMPDIR:-/tmp}/orchestrator.XXXXXX"); echo "$repo $dir"
```

状況表を開く。`<skill_dir>` は、この SKILL.md があるフォルダ

```sh
rex run -b "$REX_BLOCK" --split=right --ratio 40 --focus=false --label board --cwd "$repo" -- bash <skill_dir>/board.sh "$dir"
```

## 手順

1. 頼まれた仕事を、1つの PR になる単位に分ける。触るファイルが重なる仕事は分けない。仕事ごとに英小文字とハイフンの名前を付ける
2. 仕事ごとに `$dir/<name>.md` に依頼を書く。1行目は `# <タスク名>` にし、目的、範囲、完了の条件、ユーザーから聞いた前提を続ける
3. 仕事ごとにワーカーを立てる。出力の `block_ids[0]` を `$dir/<name>.block` に書き、`<name>` を `$dir/order` の末尾に足す。全員が `ListAgents` に出るのを確かめる。同じ名前の worktree が残っていたら、ユーザーに見せて決めてもらう

   ```sh
   rex window new <name> -c "$repo" --env CLAUDE_CONFIG_DIR --focus=false --json -- \
     claude -n <name> -w <name> --permission-mode auto --add-dir "$dir" \
       --append-system-prompt "コードに関わる指示を受けたら kazuki-mode スキルに従う。その内容が会話に見当たらなければ、読み込み直してから進める。"
   ```

4. `SendMessage` で依頼する。`to` はワーカーの名前で、`notify_when_idle: true` を付ける。`<self>` は `ListAgents` の先頭行に出る自分の名前

   ```text
   /kazuki-mode $dir/<name>.md の作業をし、PR を作るまで進める。
   工程が変わるたびに、1行目に現在の工程、2行目から先に人間に求める判断を1件1行（判断、タブ、背景：なぜ決める必要があるか、選択肢、推奨とその理由）で書いて $dir/<name>.status を上書きする。判断を待つあいだも進められる作業は進める。判断への答えはこのセッションへの入力で届くので、受けたらその行を消す。
   範囲外で見つけた課題（今回の PR では直さないもの）は、見つけたときに `- [ ] <対象と内容>` の1行で $dir/<name>.issues に追記する。詳細（場所、起きていること、直し方の案）は、その行のすぐ下に2つの空白で字下げした行で書く。この形を崩さず、`[x]` にはしない。既存の行を並べ替えたり消したりしない（番号がずれるため）。
   終わったら PR の URL か止まった理由を $dir/<name>.result に書き、SendMessage で <self> に要約を返す。
   ```

   依頼を送るたび、答えや指示を送るたび、ワーカーから返事を受けるたびに、やり取りの要約を1行で `$dir/chat` に足す。ワーカーからの返事なら、送り手を `<name>`、受け手を `hub` にする。要約には改行とタブを入れない

   ```sh
   printf '%s\t%s\t%s\t%s\n' "$(date +%H:%M)" hub <name> '<要約>' >>"$dir/chat"
   ```

5. 返事を待つ。返事と手が空いた通知は自動で届くので、`ListAgents` を繰り返し呼んだり催促したりしない。通知が来て返事がなければ `rex capture -b <block_id> --trim` で画面を見て、判断の線引きに従って答えるか、ユーザーに回す。ユーザーは `/answer` で判断に答えられる
6. 仕事が完了したか、ユーザーが取りやめたら片付ける。コミットしていない変更が残っていたら、消さずにユーザーに伝える。全部の仕事が取りやめになるか、その PR がマージされるか閉じられ、未チェックの別件が残っていなければ、状況表も閉じる

   ```sh
   rex window close <window_id>
   git -C "$repo" worktree unlock .claude/worktrees/<name>
   git -C "$repo" worktree remove .claude/worktrees/<name>
   ```

**報告:** ワーカーごとに、PR の URL か止まった理由と要約、未チェックの別件。決めてほしいことがあれば、その背景と推奨。
