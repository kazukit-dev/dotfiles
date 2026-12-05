---
name: neverthrow
description: |-
  neverthrow の Result / ResultAsync を使ったエラー処理のベストプラクティス。neverthrow を使うコードを書く・直す・レビューするときに使う。
metadata:
  author: kazukit
  version: 0.1.0
---

# neverthrow

API のシグネチャは [references/api.md](references/api.md) を読む。

## 何を Result にするか

- 書き込みなど、失敗の扱いを誤るとバグになる処理を中心に `Result` / `ResultAsync` にする
- 読み取りは、見つからない・すでにあるなど、結果が業務の失敗になるものだけ `Result` にする

## 失敗の型

- 失敗は、業務の言葉で名前を付けた判別可能なユニオンにする（`{ type: "NotFound"; id: string }` など）
- 起こりえない状態は失敗の型に入れず、ブランド型などで型を制限して、表現できないようにする
- 層の境界では `mapErr` で、その層の失敗の型に変換する
- `Result` を返す関数には戻り値の型を書く

## 例外との境界

- Promise を返す関数は `fromPromise` で、例外を投げる関数は `fromThrowable` で `Result` にする

## つなぎ方

- メソッドチェーンで書く。1つの関数は1つのことだけを行って次の状態の値を返し、`andThen` でつないで状態を遷移させる
- 最初の入力は `ok(input).andThen(...)` から始める
- `undefined` を返す関数は避ける。書き込みや検査など、値を変えずに挟む関数は、失敗を伝えるなら `andThrough`、失敗を無視してよいなら `andTee` で挟む
- 後の段階で前の値が要るときは、それらをまとめた新しい状態のオブジェクトを返す
- 複数の `Result` を配列やタプルにまとめて処理するときは `combine`、失敗をすべて集めるときは `combineWithAllErrors`

```ts
const register = (input: RegisterInput) =>
  ok(input)
    .andThen(validate)
    .asyncAndThrough(ensureEmailNotTaken)
    .map(toUser)
    .andThen(saveUser)
    .andTee(logRegistered)
```

## 取り出し

- 返された `Result` は、HTTP ハンドラーなどの最も外側で `match` で処理する
- `_unsafeUnwrap` / `_unsafeUnwrapErr` は、テストで値を取り出すときに使う
