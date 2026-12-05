# neverthrow API（v8.2.0）

出典: https://github.com/supermacro/neverthrow

## 作る

| API | シグネチャ |
|---|---|
| `ok` | `ok<T, E = never>(value: T): Ok<T, E>` |
| `err` | `err<T = never, E>(error: E): Err<T, E>` |
| `fromPromise` | `fromPromise<T, E>(promise: PromiseLike<T>, errorFn: (e: unknown) => E): ResultAsync<T, E>` |
| `fromThrowable` | `fromThrowable<Fn, E>(fn: Fn, errorFn?: (e: unknown) => E): (...args: Parameters<Fn>) => Result<ReturnType<Fn>, E>` |

## つなぐ

`Result` と `ResultAsync` の両方にある。`ResultAsync` では、渡す関数が `Promise` や `ResultAsync` を返してもよい。

| メソッド | シグネチャ（`Result<T, E>`） | 説明 |
|---|---|---|
| `map` | `map<U>(f: (t: T) => U): Result<U, E>` | 成功の値を変換する |
| `mapErr` | `mapErr<F>(f: (e: E) => F): Result<T, F>` | 失敗の値を変換する |
| `andThen` | `andThen<U, F>(f: (t: T) => Result<U, F>): Result<U, E \| F>` | 成功なら次の `Result` につなぐ |
| `orElse` | `orElse<U, A>(f: (e: E) => Result<U, A>): Result<T \| U, A>` | 失敗なら回復する |
| `andThrough` | `andThrough<F>(f: (t: T) => Result<unknown, F>): Result<T, E \| F>` | `f` を実行し、失敗ならその失敗、成功なら元の値を返す |
| `andTee` | `andTee(f: (t: T) => unknown): Result<T, E>` | `f` を実行し、結果にかかわらず元の値を返す。`ResultAsync` では `f` の Promise を待ち、reject や失敗を無視する |

`Result` から `ResultAsync` を返す関数につなぐときは、`asyncAndThen`、`asyncAndThrough`、`asyncMap` を使う。チェーンが `ResultAsync` になったあとは、`async` の付かない `andThen`、`andThrough`、`map` を使う。

## まとめる

配列リテラルを渡すと、タプルとして推論される（`as const` は要らない）。

| API | シグネチャ | 説明 |
|---|---|---|
| `Result.combine` / `ResultAsync.combine` | `combine([r1, r2, ...]): Result<[T1, T2, ...], E1 \| E2 \| ...>` | すべて成功なら値の配列（タプル）、そうでなければ最初の失敗 |
| `Result.combineWithAllErrors` / `ResultAsync.combineWithAllErrors` | `combineWithAllErrors([r1, r2, ...]): Result<[T1, T2, ...], (E1 \| E2 \| ...)[]>` | 失敗をすべて集める |

## 取り出す

| メソッド | シグネチャ（`Result<T, E>`） | 説明 |
|---|---|---|
| `match` | `match<A, B = A>(ok: (t: T) => A, err: (e: E) => B): A \| B` | `ResultAsync` では `Promise<A \| B>` |
| `unwrapOr` | `unwrapOr<A>(v: A): T \| A` | `ResultAsync` では `Promise<T \| A>` |
| `_unsafeUnwrap` | `_unsafeUnwrap(): T` | 失敗なら例外。テスト用 |
| `_unsafeUnwrapErr` | `_unsafeUnwrapErr(): E` | 成功なら例外。テスト用 |

`ResultAsync` には `_unsafe` 系がないので、`await` して `Result` にしてから呼ぶ（`(await f())._unsafeUnwrapErr()`）。
