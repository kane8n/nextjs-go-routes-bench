# nextjs-go-routes-bench

Next.js 16.5 で実験的に入った Go の Route Handler（`route.go`）を試し、同じ処理を書いた TypeScript の Route Handler（`route.ts`）と性能を比べるためのサンプルです。

## 必要なもの

- Node.js と pnpm
- Go 1.24 以上（`next dev` と `next build` で必要）
- [k6](https://k6.io/)（計測する場合）

動作確認は Next.js 16.5.1、Node.js 26.12.0、Go 1.26.6、macOS（Apple Silicon）で行いました。

## エンドポイント

同じ処理を TypeScript と Go の両方で実装しています。

| パス | 処理 |
|---|---|
| `/api/ts/hello`、`/api/go/hello` | 固定の JSON を返す |
| `/api/ts/json`、`/api/go/json` | 配列を生成して JSON で返す。件数は `?n=` で指定（既定は 1000 件、約 74 KB） |
| `/api/ts/cpu`、`/api/go/cpu` | 200 万までの素数を篩で数える |
| `/api/go/info` | Go ワーカーの `GOMAXPROCS` と CPU 数を返す |

## 動かす

```sh
pnpm install
pnpm build
PORT=3100 pnpm start
```

## 計測する

サーバーを起動した状態で実行します。

```sh
k6 run bench/smoke.js
bench/run.sh node-front
node bench/summarize.mjs bench/results/node-front.jsonl
```

`bench/all.sh` は、サーバーの起動と停止を含めて次の 3 構成を順に計測します（約 36 分）。

| ラベル | 構成 |
|---|---|
| `node-front-v2` | 通常の `next start` |
| `switchyard-v2` | Switchyard を前段に置いた `next start --experimental-new-server` |
| `node-front-gomaxprocs1` | 通常の `next start` で、Go のスレッド数を 1 に制限 |

```sh
pnpm build
bench/all.sh
```

## Switchyard のビルド

Switchyard のバイナリは npm パッケージに含まれていないので、Next.js のソースからビルドします。`bench/all.sh` は `bench/bin/switchyard-darwin-arm64` を参照します。

```sh
git clone --depth 1 --branch v16.5.1 --filter=blob:none --sparse https://github.com/vercel/next.js.git
cd next.js
git sparse-checkout set packages/next/src/server/switchyard
cd packages/next/src/server/switchyard
go build -o /path/to/nextjs-go-routes-bench/bench/bin/switchyard-darwin-arm64 .
```

単体で起動する場合は次の通りです。

```sh
__NEXT_EXPERIMENTAL_SWITCHYARD_BINARY="$PWD/bench/bin/switchyard-darwin-arm64" \
  PORT=3200 pnpm exec next start --experimental-new-server
```

## 計測結果

`bench/results/` に、計測ごとの生データを置いています。

| ファイル | 内容 |
|---|---|
| `<label>.jsonl` | 1 計測 1 行。RPS、p50、p95、p99、エラー率 |
| `<label>.cpu.tsv` | 計測中に Node.js、Go ワーカー、Switchyard が使った CPU 秒 |
| `<label>.smoke.txt` | 計測前の応答確認 |

計測は Apple M5 Pro（18 コア）で、負荷ツールとサーバーを同じマシンで動かしています。絶対値ではなく相対比較として見てください。
