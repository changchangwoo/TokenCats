<p align="center">
  <img src="app/TokenCats/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="96" alt="TokenCats">
</p>

<h1 align="center">TokenCats</h1>

<p align="center">
  <a href="https://github.com/changchangwoo/TokenCats/actions/workflows/ci.yml"><img src="https://github.com/changchangwoo/TokenCats/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <img src="https://img.shields.io/badge/macOS-14+-2F6FDE?logo=apple&logoColor=white" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white" alt="Swift 6">
  <img src="https://img.shields.io/badge/Apple%20Silicon%20%C2%B7%20Intel-universal-555555" alt="Apple Silicon · Intel">
  <img src="https://img.shields.io/badge/Claude%20Code%20%C2%B7%20Codex-supported-D97757" alt="Claude Code · Codex">
  <img src="https://img.shields.io/badge/license-GPL--3.0-4CAF50" alt="license GPL-3.0">
</p>

<p align="center">
  <a href="README.md">English</a> · <a href="README.ko.md">한국어</a> · <a href="README.zh-CN.md">简体中文</a> · <b>日本語</b>
</p>

<p align="center">
  <b>AI エージェントのトークンで猫を育てて、GitHub のプロフィールでお披露目しよう。</b><br>
  Claude Code や Codex で使ったトークンが「ちゅ〜る」に。ちゅ〜るで迎えた猫たちは、MacBook のノッチにある小さな部屋で暮らします。
</p>

<p align="center">
  <a href="docs/readme/hero.mp4"><img src="docs/readme/hero.gif" width="840" alt="黒猫があいさつし、ノッチが開くと、猫たちの部屋が GitHub のプロフィールカードに変わります"></a>
</p>

<p align="center">
  <a href="#インストール">インストール</a> · <a href="#github-プロフィールを飾る">GitHub プロフィールを飾る</a> · <a href="docs/readme/hero.mp4">デモを見る · 17秒 · MP4</a>
</p>

<hr>

> TokenCats は現在、**Claude Code** と **Codex** のトークン使用量を集計します。<br>
> 今後は Gemini CLI や Kiro などにも対応する予定です。開発に参加してくださる方も大歓迎です！

<p align="center">
  <a href="docs/readme/notch.mp4"><img src="docs/readme/notch.gif" width="636" alt="月夜の竹林で、黒猫がゆっくりまばたき。シャム猫は歩くドラゴンリーを目で追い、ノルウェージャンはうとうとしています"></a>
</p>

- ノッチを閉じているときは、猫たちがその両側に座っています。
- ノッチにポインタを合わせると部屋が開きます。猫たちは歩いたり、毛づくろいをしたり。なでるとハートが浮かびます。
- なでたり、ちゅ〜るをあげたりすると、親密度が最大 Lv.99 まで上がります。名前も一匹ずつ付けられます。
- 部屋の下には、ちゅ〜るの残高、今日使ったトークン数、Claude と Codex の利用上限やサービスの稼働状況が表示されます。

### デスクトップにも一匹

猫を右クリックして **Take to desktop** を選ぶと、作業中もそばでエージェントの様子を見守ってくれます。

<p align="center">
  <a href="docs/readme/desktop.mp4"><img src="docs/readme/desktop.gif" width="840" alt="黒猫がタスクの完了をお知らせ。セッションをクリックすると、作業していたターミナルに戻れます"></a>
</p>

- 💬 エージェントの作業が完了したとき、失敗したとき、確認が必要なときにお知らせします。
- 🚨 使用量が上限の 70% と 90% を超えると、吹き出しでお知らせします。
- 👆 猫をクリックすると今日のセッションが開きます。セッションをクリックすると、そのターミナルに移動できます。猫を長押しすると、なでられます。
- 🖐️ ドラッグで好きな場所に移動できます。右クリックでサイズを変えたり、ノッチに戻したりできます。

<details>
<summary>どのターミナルに移動できますか？</summary>

Orca、macOS のターミナル、iTerm2、WezTerm、cmux と、それらの中で開いている tmux ペインに対応しています。ターミナルと iTerm2 ではオートメーションの許可を求められることがあります。cmux には `CMUX_SOCKET_MODE=allowAll` が必要です。実際に一連の操作を確認済みなのは、現時点では Orca のみです。Codex デスクトップアプリ内のチャットは対象外です。
</details>

### 一緒に過ごすほど仲良しに

猫の顔のそばでポインタを止めてみてください。最初は目で追うだけだった猫も、仲良くなると首をかしげてゆっくりまばたき。Lv.81 からは、まばたきであいさつするときに小さなハートが浮かぶこともあります。

<p align="center">
  <a href="docs/readme/bond.mp4"><img src="docs/readme/bond.gif" width="720" alt="同じポインタの動きに対する、親密度 Lv.1 と Lv.99 の黒猫の反応の違い"></a>
</p>

### 猫の育て方

<table>
<tr>
<td width="50%"><img src="docs/readme/store.png" width="100%" alt="お迎えボックスと部屋の背景を購入できるショップ"></td>
<td>

1. 🪙 **コードを書く。** Claude Code と Codex で使ったトークンを集計します。
2. 🐟 **ちゅ〜るを貯める。** 1 トークンにつき、ちゅ〜る 1 個。毎日 3 つのミッションでボーナスももらえます。
3. 📦 **猫を迎える。** お迎えボックスは 1 箱 1,000 万ちゅ〜るです。
4. 🏠 **部屋を飾る。** 背景や小物を購入できます。
5. 🖼️ **お披露目する。** 猫たちの部屋を GitHub のプロフィールカードにできます。

</td>
</tr>
</table>

<details>
<summary>ちゅ〜るの計算方法は？</summary>

- キャッシュされていない入力、キャッシュへの書き込み、出力の 3 種類のトークンが対象です。
- 同じ内容を読み込むたびに使用量が膨らむのを防ぐため、キャッシュから読み出したトークンは含めません。
- 1 日の合計はその日の終わりに確定します。後でログファイルを削除しても、獲得済みのちゅ〜るは減りません。
</details>

### 使用量をひと目で確認

<table>
<tr>
<td width="50%"><img src="docs/readme/stats.png" width="100%" alt="1 年分の活動グラフ、直近 7 日間の曜日別トークン数、Claude と Codex の内訳を表示する統計画面"></td>
<td>

- **1 年分の活動グラフ**に、毎日のトークン数を GitHub の草のように色分けして表示します。たくさん使った日には肉球のスタンプが付きます。
- **365 日間の合計、1 日あたりの平均、連続使用日数**をまとめて確認できます。
- **直近 7 日間**の曜日別トークン数、Claude と Codex の内訳、API 料金に基づく推定コストも表示します。

</td>
</tr>
</table>

### 自分だけの部屋に

<table>
<tr>
<td width="50%"><img src="docs/readme/collection.png" width="100%" alt="部屋の背景や一緒に暮らす猫を選べるコレクション画面"></td>
<td>

9 種類の背景や小物を選べます。トークン数や 1 年分の活動グラフをカードに表示するかどうかも設定できます。

- コレクションで背景を選ぶと、すぐに部屋に反映されます。
- 部屋で暮らせるのは 4 匹まで。ほかの猫はコレクションで待っています。

</td>
</tr>
</table>

### GitHub プロフィールを飾る

猫たちの部屋と 1 年分のトークン使用量を GitHub のプロフィールに載せてみましょう。

<p align="center">
  <a href="docs/readme/profile.mp4"><img src="docs/readme/profile.gif" width="840" alt="同じ 4 匹と活動グラフを、温かな部屋、雪景色、桜、月夜の水郷、月夜の竹林の 5 つの背景で紹介します"></a><br>
  <sub>動画は 5 種類の背景の例です。実際のプロフィールには、選んだ背景が表示されます。</sub>
</p>

初期設定で **Connect with GitHub** → **Add to README** の順に選びます。

サーバーの用意は不要です。カードはプロフィール用リポジトリの `catroom` ブランチに SVG ファイル 1 枚として保存されます。README はマーカーで囲んだ部分だけを更新します。

<details>
<summary>プロフィール用リポジトリを初めて使う方へ</summary>

GitHub で自分のユーザー名と同じ名前の公開リポジトリ（例：`changchangwoo/changchangwoo`）を作ると、その README がプロフィールの先頭に表示されます。まだない場合は、アプリに作成用のリンクが表示されます。
</details>

<details>
<summary>手動で追加するには？</summary>

次のブロックを README に貼り付け、2 か所の `username` を自分の GitHub ユーザー名に置き換えてください。

```md
<!-- tokencats:start -->
<a href="https://github.com/changchangwoo/TokenCats"><img src="https://raw.githubusercontent.com/username/username/catroom/catroom.svg" width="100%" alt="猫の部屋と AI エージェントの活動記録"></a>
<!-- tokencats:end -->
```
</details>

### お迎えを待っている猫たち

お迎えボックスからは、レア度に応じて 1 匹の猫が出てきます。
レアには **ドラゴンリー**、ユニークには **パンダ猫** がいます。

| レア度 | 確率 | 猫 |
|---|---|---|
| コモン | 50% | <img src="docs/readme/cat-black.png" width="64" alt="黒猫"> <img src="docs/readme/cat-cheese.png" width="64" alt="茶トラ"> <img src="docs/readme/cat-split.png" width="64" alt="三毛猫"> <img src="docs/readme/cat-tabby.png" width="64" alt="サバトラ"> |
| アンコモン | 30% | <img src="docs/readme/cat-white.png" width="64" alt="白猫"> <img src="docs/readme/cat-tuxedo.png" width="64" alt="タキシード"> <img src="docs/readme/cat-cream.png" width="64" alt="クリーム"> |
| レア | 15% | <img src="docs/readme/cat-siamese.png" width="64" alt="シャム"> <img src="docs/readme/cat-sphynx.png" width="64" alt="スフィンクス"> <img src="docs/readme/cat-dragon-li.png" width="64" alt="ドラゴンリー"> |
| ユニーク | 5% | <img src="docs/readme/cat-foxfire.png" width="64" alt="狐火"> <img src="docs/readme/cat-norwegian.png" width="64" alt="ノルウェージャン"> <img src="docs/readme/cat-panda.png" width="64" alt="パンダ猫"> |

### インストール

```sh
brew install --cask changchangwoo/tap/tokencats
```

- macOS 14 以降に対応しています。ノッチのない Mac ではメニューバーの高さに合わせて表示されます。
- アプリは 1 日 1 回、新しいバージョンを確認し、インストール前にお知らせします。`brew upgrade --cask tokencats` でも更新できます。

<details>
<summary>インストールできない、または開けない場合</summary>

- 上記のコマンドを省略せずに入力してください。Homebrew では `tokencats` だけを指定してもインストールできません。
- アプリはアドホック署名済みですが、Apple の公証は受けていません。Homebrew の Cask は、アプリを開けるように `TokenCats.app` の隔離属性を削除します。
- [Releases](https://github.com/changchangwoo/TokenCats/releases) から ZIP を直接ダウンロードすると、初回起動時に macOS がアプリを開けないと表示します。「システム設定」→「プライバシーとセキュリティ」の下部で「このまま開く」を選ぶか、ターミナルで `xattr -dr com.apple.quarantine /Applications/TokenCats.app` を実行してください。
</details>

<details>
<summary><b>プライバシー</b> — 読み取り・書き込み・送信する情報</summary>
<br>

| | |
|---|---|
| **読み取り** | `~/.claude` と `~/.codex` 内の使用ログからトークン数とモデル名だけを集計します。プロンプトの内容は保存も送信もしません。 |
| **書き込み** | 有効にした場合に限り、Claude Code と Codex の設定ファイルにフックを 1 件ずつ、Claude Code にステータスラインの設定を 1 件追加します。元の設定はバックアップされ、無効にすると復元されます。 |
| **送信** | エージェントの使用ログとプロンプトは Mac 内に残ります。通信先と目的は以下のとおりです。<br>• `status.claude.com` と `status.openai.com` で、ホーム画面の表示中と Claude Code のリクエスト失敗後に公開の稼働状況を確認します。<br>• Fable の週間上限を表示するため、ホーム画面の表示中に Claude Code の `/usage` コマンドを最大 15 分に 1 回実行します。Claude Code が Anthropic と通信する場合があります。TokenCats が保持するのは割合だけです。<br>• GitHub 連携時のみ、ログイン、カードのアップロード、プロフィール README の指定部分の更新に `github.com` と `api.github.com` を使います。<br>• `raw.githubusercontent.com` で 1 日 1 回、新しいバージョンを確認します。設定の「About」で無効にできます。 |
| **アクセス解析** | なし |
| **アカウント** | GitHub 連携は任意です。ログイン済みの gh を使うか、TokenCats GitHub App にプロフィール用リポジトリだけへのアクセスを許可してください。 |

- 設定を編集する際は、既存の設定や他のツールのフックをそのまま残します。
- フックは連携後に新しく開いたセッション、または開き直したセッションで有効になります。
- Codex では連携後に Codex 内の `/hooks` でフックを一度承認してください。
</details>

### 開発に参加する

- プロジェクトの構成は [ARCHITECTURE.md](ARCHITECTURE.md) をご覧ください。
- 開発のルールは [CONTRIBUTING.md](CONTRIBUTING.md) にあります。
- 猫や部屋のアートを追加するには [art-src/README.md](art-src/README.md) をご覧ください。

TokenCats はオープンソースです。新しい猫や部屋、小物など、一緒に作ってくださる方をいつでも歓迎しています！

### 謝辞

- TokenCats は [boring.notch](https://github.com/TheBoredTeam/boring.notch)（GPL-3.0）をベースに開発しました。ノッチのウインドウと開閉アニメーションが引き継がれています。詳細は [NOTICE.md](NOTICE.md) をご覧ください。
- カードのフォントには [Baloo 2](https://fonts.google.com/specimen/Baloo+2) を使用しています。

### ライセンス

GPL-3.0

<p align="center">
  <a href="docs/readme/goodnight.mp4"><img src="docs/readme/goodnight.gif" width="840" alt="月明かりの下で黒猫がこっくり。少し目を開けて、またうとうとします"></a>
</p>

<p align="center">
  今日もコーディング、お疲れさまでした。🐾<br>
  猫たちを気に入っていただけたら、ぜひ TokenCats に ⭐ をお願いします。
</p>
