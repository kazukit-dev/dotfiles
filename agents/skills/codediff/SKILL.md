---
name: codediff
description: |-
  Neovim の CodeDiff を Rex か herdr の別のペインで開き、差分を左右に並べて見せる。作業ツリーの変更、worktree でブランチを分けてからの変更、ブランチやコミットの間の差分を見られる。「diff を見せて」「worktree の差分を見せて」「main との差分を開いて」「CodeDiff で開いて」と頼まれたときや、サブエージェントが worktree で作った変更を確かめるときに使う。
metadata:
  author: kazukit
  version: 0.1.0
---

# CodeDiff

差分を、ユーザーが自分で見て回れる形で開く。Claude Code の `/diff` は、セッションを始めたディレクトリの変更しか見せないので、worktree やリビジョンの間の差分はこのスキルで開く。

## 準備

`test -n "${REX_BLOCK:-}"` が通れば Rex、`test "${HERDR_ENV:-}" = 1` が通れば herdr で開く。どちらも通らなければ、開けないと伝え、手順2で決めた `nvim -c 'CodeDiff <引数>'` をユーザーに渡す。

## 手順

1. 開くリポジトリ `repo` を決める。worktree の差分なら `git worktree list` からその worktree のパスを選ぶ。どれか決められなければ、一覧を示して聞く。それ以外は今のリポジトリにする
2. 依頼から CodeDiff の引数を決める

   | 依頼 | 引数 | 見えるもの |
   |---|---|---|
   | 指定なし | なし | 作業ツリーの変更（コミットしていないもの） |
   | worktree の差分 | `<base>...` | ブランチを分けてからの変更。コミット済みとコミットしていないものの両方 |
   | 1つのリビジョン（`HEAD~3`、`main` など） | `<rev>` | そのリビジョンから今の作業ツリーまで |
   | 2つのリビジョン（`A B`、`A..B`） | `A B` | A から B まで |
   | 分岐点から（`A...B`） | `A...B` | A と B の分岐点から B まで |
   | パスで絞る | 上の引数に `-- <path>` を足す | そのパスの中だけ |

   `<base>` はリモートの既定のブランチにする。`git -C "$repo" symbolic-ref --short refs/remotes/origin/HEAD` の `origin/` を除いた名前。
   指定されたリビジョンは、開く前に `git -C "$repo" rev-parse --verify --quiet "<rev>^{commit}"` で確かめる。なければ開かずに伝える

3. 別のペインで開く

   Rex では、今のペインの左に開き、フォーカスは動かさない。

   ```sh
   block=$(rex split -b "$REX_BLOCK" --split=left --focus=false --label codediff --cwd "$repo" --interactive --json -- \
     nvim -c "CodeDiff <引数>" | jq -r '.block_ids[0]')
   echo "$block"
   ```

   herdr には左に開く方法がないので、右に開く。

   ```sh
   pane=$(herdr pane split --current --direction right --cwd "$repo" --no-focus | jq -r .result.pane.pane_id)
   herdr pane run "$pane" "nvim -c 'CodeDiff <引数>'"
   echo "$pane"
   ```

4. 数秒待ってから画面を読み、変更したファイルの一覧（`Changes (N)`）が出ているかを確かめる。Rex では `rex capture -b "$block" --trim`、herdr では `herdr pane read "$pane" --source visible`。エラーが出ているか、一覧が空なら、そのことを伝える

**報告:** 開いた場所、比べたもの（リポジトリと引数）、変更したファイルの数。操作として、ペインへの移り方（Rex では `Cmd+Shift+H`）、一覧で Enter を押すとそのファイルの差分に切り替わること、`:qa` で閉じるとペインも閉じることを添える。
