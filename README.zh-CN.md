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
  <a href="README.md">English</a> · <a href="README.ko.md">한국어</a> · <b>简体中文</b> · <a href="README.ja.md">日本語</a>
</p>

<p align="center">
  <b>用 AI 智能体的 Token 养猫，再把它们晒到你的 GitHub 个人主页上。</b><br>
  你在 Claude Code 和 Codex 里用掉的 Token 会变成猫条，用猫条领养的猫咪就住在 MacBook 刘海里的小房间里。
</p>

<p align="center">
  <a href="docs/readme/hero.mp4"><img src="docs/readme/hero.gif" width="840" alt="黑猫向你眨眼，刘海里的房间展开，变成一张 GitHub 个人主页卡片。"></a>
</p>

<p align="center">
  <a href="#安装">安装</a> · <a href="#装扮你的-github-个人主页">装扮你的 GitHub 个人主页</a> · <a href="docs/readme/hero.mp4">观看 17 秒演示 · MP4</a>
</p>

<hr>

> TokenCats 目前读取 **Claude Code** 和 **Codex** 的 Token。<br>
> 之后计划支持 Gemini CLI、Kiro 等更多智能体。随时欢迎一起参与贡献！

<p align="center">
  <a href="docs/readme/notch.mp4"><img src="docs/readme/notch.gif" width="636" alt="月下竹林里，黑猫眨眨眼，暹罗猫看着狸花猫走过，挪威森林猫打起了瞌睡。"></a>
</p>

- 刘海合上时，猫咪们坐在刘海两侧。
- 把鼠标移到刘海上，房间就会打开。猫咪会在里面走动、舔毛，摸一摸还会冒出爱心。
- 摸摸猫咪或喂它猫条，亲密度等级最高能升到 99。还可以给每只猫咪取名。
- 房间下方可以看到你的猫条、今天用的 Token、Claude 和 Codex 的额度，以及各服务是否正常。

### 桌面上也来一只

右键点击猫咪，选择**带到桌面**，它就会在你工作时一直陪着你。

<p align="center">
  <a href="docs/readme/desktop.mp4"><img src="docs/readme/desktop.gif" width="840" alt="黑猫提醒你任务已完成。点击会话就能回到对应的终端。"></a>
</p>

- 💬 智能体完成任务、失败或在等你确认时，它会告诉你。
- 🚨 额度用量超过 70% 和 90% 时，它会用气泡提醒你。
- 👆 单击猫咪查看今天的会话，点击会话即可跳转到对应的终端。长按猫咪可抚摸它。
- 🖐️ 拖动可以换位置，右键点击可以调整大小，或把它送回刘海。

<details>
<summary>哪些终端支持跳转？</summary>

Orca、终端（Terminal.app）、iTerm2、WezTerm 和 cmux，以及其中的 tmux 面板。终端和 iTerm2 可能会请求“自动化”权限，cmux 需要设置 `CMUX_SOCKET_MODE=allowAll`。目前只有 Orca 做过完整验证。Codex 桌面应用里的对话不支持跳转。
</details>

### 相处越久，越亲近

把光标停在猫咪脸旁。起初它只是用眼睛跟着光标走，熟悉你后，它还会歪歪头，慢慢眨眼向你打招呼。从 Lv.81 开始，猫咪眨眼打招呼时偶尔还会冒出一颗小爱心。

<p align="center">
  <a href="docs/readme/bond.mp4"><img src="docs/readme/bond.gif" width="720" alt="同一只黑猫在亲密度 Lv.1 和 Lv.99 时对光标的不同反应。"></a>
</p>

### 怎么玩

<table>
<tr>
<td width="50%"><img src="docs/readme/store.png" width="100%" alt="出售领养盒和房间背景的商店"></td>
<td>

1. 🪙 **写代码。** TokenCats 统计你在 Claude Code 和 Codex 里用掉的 Token。
2. 🐟 **攒猫条。** 一个 Token 就是一根猫条，每天完成三个小任务还能拿到额外奖励。
3. 📦 **领养。** 一个领养盒需要 1000 万根猫条。
4. 🏠 **布置。** 为房间购买背景和道具。
5. 🖼️ **晒出来。** 你的房间会变成 GitHub 个人主页卡片。

</td>
</tr>
</table>

<details>
<summary>猫条具体是怎么算的？</summary>

- 三类 Token 计入猫条：未缓存的输入、缓存写入和输出。
- 从缓存读回的 Token 不计入。同样的内容每读一次都算的话，数字会虚高太多。
- 每一天结束后，当天的总数就会固定下来，所以即使日志文件被删除，已经赚到的猫条也不会减少。
</details>

### 用量一目了然

<table>
<tr>
<td width="50%"><img src="docs/readme/stats.png" width="100%" alt="统计页面：一年活动图、最近 7 天每天的 Token，以及 Claude 和 Codex 的占比"></td>
<td>

- **一年活动图：** 每天的 Token 像 GitHub 贡献图一样上色，用得多的日子会盖上猫爪印。
- **365 天总量、日均用量和连续使用天数**，一眼就能看到。
- **最近 7 天：** 每天的 Token、Claude 和 Codex 的占比，以及按 API 价格估算的费用。

</td>
</tr>
</table>

### 打造你自己的房间

<table>
<tr>
<td width="50%"><img src="docs/readme/collection.png" width="100%" alt="收藏页面：选择背景，并选择住在房间里的猫咪"></td>
<td>

九种背景和各种道具任你挑选，卡片上显示什么（Token 数、一年活动图）也由你决定。
- 在收藏里点一下背景，房间马上就会换。
- 房间里住四只猫，其余的在收藏里等着。

</td>
</tr>
</table>

### 装扮你的 GitHub 个人主页

把猫咪的房间和过去一年的 Token 用量一起展示在 GitHub 个人主页上。

<p align="center">
  <a href="docs/readme/profile.mp4"><img src="docs/readme/profile.gif" width="840" alt="同样的四只猫和活动记录，依次搭配温馨小屋、雪景、樱花、月下水乡和月下竹林五种背景"></a><br>
  <sub>这里展示了五种背景。你的个人主页会显示你选定的那一种。</sub>
</p>

首次设置时，依次点击**通过 GitHub 连接** → **添加到 README**。

无需额外的服务器。TokenCats 将一张 SVG 卡片保存到个人主页仓库的 `catroom` 分支，只更新 README 中标记的区域。

<details>
<summary>第一次听说个人主页仓库？</summary>

在 GitHub 上创建一个与你的用户名同名的公开仓库（例如 `changchangwoo/changchangwoo`），它的 README 就会显示在你个人主页的顶部。如果你还没有，应用会给你一个创建它的链接。
</details>

<details>
<summary>想手动添加？</summary>

应用会在你的 README 里插入下面这段内容。你也可以自己粘贴（把 `username` 换成你的用户名）。

```md
<!-- tokencats:start -->
<a href="https://github.com/changchangwoo/TokenCats"><img src="https://raw.githubusercontent.com/username/username/catroom/catroom.svg" width="100%" alt="My cat room and agent activity"></a>
<!-- tokencats:end -->
```
</details>

### 可爱的猫咪在等你！

打开领养盒，就会按稀有度出现一只猫咪。
你有机会领养到稀有的 **狸花喵** 和特殊的 **熊猫喵**。

| 稀有度 | 出现概率 | 猫咪 |
|---|---|---|
| 普通 | 50% | <img src="docs/readme/cat-black.png" width="64" alt="黑猫"> <img src="docs/readme/cat-cheese.png" width="64" alt="橘猫"> <img src="docs/readme/cat-split.png" width="64" alt="三花猫"> <img src="docs/readme/cat-tabby.png" width="64" alt="狸花猫"> |
| 少见 | 30% | <img src="docs/readme/cat-white.png" width="64" alt="白猫"> <img src="docs/readme/cat-tuxedo.png" width="64" alt="礼服猫"> <img src="docs/readme/cat-cream.png" width="64" alt="奶油猫"> |
| 稀有 | 15% | <img src="docs/readme/cat-siamese.png" width="64" alt="暹罗猫"> <img src="docs/readme/cat-sphynx.png" width="64" alt="斯芬克斯猫"> <img src="docs/readme/cat-dragon-li.png" width="64" alt="狸花喵"> |
| 特殊 | 5% | <img src="docs/readme/cat-foxfire.png" width="64" alt="狐火"> <img src="docs/readme/cat-norwegian.png" width="64" alt="挪威森林猫"> <img src="docs/readme/cat-panda.png" width="64" alt="熊猫喵"> |

### 安装

```sh
brew install --cask changchangwoo/tap/tokencats
```

- 需要 macOS 14 或更高版本。在没有刘海的 Mac 上，它会以菜单栏的高度显示。
- 应用会自动更新：每天检查一次新版本，安装前会先询问你。也可以运行 `brew upgrade --cask tokencats`。

<details>
<summary>无法安装或打不开时</summary>

- 请像上面那样输入完整名称。只写 `tokencats` 的话，Homebrew 会拒绝安装。
- 应用使用 ad-hoc 签名，没有经过 Apple 公证。Homebrew cask 会移除 `TokenCats.app` 的 macOS 隔离属性，让它可以打开。
- 如果你是从 [Releases](https://github.com/changchangwoo/TokenCats/releases) 直接下载 zip，第一次打开时 macOS 会提示无法打开。请打开“系统设置 › 隐私与安全性”，滚动到底部点击**仍要打开**，或者在终端里运行 `xattr -dr com.apple.quarantine /Applications/TokenCats.app`。
</details>

<details>
<summary><b>隐私</b> — 读取什么、写入什么、发送什么</summary>
<br>

| | |
|---|---|
| **读取** | `~/.claude` 和 `~/.codex` 下的使用日志。只统计 Token 数和模型名称，提示词内容不会被保存或发送 |
| **写入** | 仅在你开启时：在 Claude Code 和 Codex 的设置文件里各加一行 Hooks 配置，并为 Claude Code 加一条状态栏配置。原有设置会先备份，关闭后恢复原样 |
| **发送** | 智能体的使用日志和提示词都留在你的 Mac 上。应用只会连接以下地址：<br>• `status.claude.com` 和 `status.openai.com`：公开的服务状态。在应用主页打开期间，以及 Claude Code 请求失败之后<br>• Claude Code 自带的 `/usage` 命令：为了显示 Fable 的每周额度，在应用主页打开期间最多每 15 分钟运行一次。Claude Code 可能会连接 Anthropic，TokenCats 只保留百分比<br>• `github.com` 和 `api.github.com`：仅在你连接 GitHub 时使用，用于登录、上传卡片，以及更新个人主页 README 中带标记的那一段<br>• `raw.githubusercontent.com`：每天一次，检查是否有新版本（可在“设置 › 关于”里关闭） |
| **数据统计** | 不收集 |
| **账号** | 连接 GitHub 是可选的。可以使用你的 gh 登录，或者只授权 TokenCats GitHub App 访问你的个人主页仓库 |

- 修改设置文件时，不会动已有的设置和其他工具的 Hooks。
- Hooks 会在连接之后新打开或重新打开的会话中生效。
- 对于 Codex，连接后请在 Codex 里用 `/hooks` 批准一次。
</details>

### 参与贡献

- 项目结构见 [ARCHITECTURE.md](ARCHITECTURE.md)（英文）。
- 协作规则见 [CONTRIBUTING.md](CONTRIBUTING.md)（英文）。
- 想添加猫咪或房间素材，请看 [art-src/README.md](art-src/README.md)（英文）。

这个项目是开源的，大门永远敞开。<br>
新的猫咪、新的房间、新的道具，以及任何新的点子——我们一直期待和贡献者一起把它做出来！

### 致谢

- TokenCats 起步于 [boring.notch](https://github.com/TheBoredTeam/boring.notch)（GPL-3.0）。<br>
  刘海窗口及其开合动画来自那里，完整清单见 [NOTICE.md](NOTICE.md)。
- 卡片字体是 [Baloo 2](https://fonts.google.com/specimen/Baloo+2)。

### 许可证

GPL-3.0

<p align="center">
  <a href="docs/readme/goodnight.mp4"><img src="docs/readme/goodnight.gif" width="840" alt="月光下，黑猫打起了瞌睡，抬头看你一眼，又睡着了。"></a>
</p>

<p align="center">
  今天写代码也辛苦啦。🐾<br>
  如果喜欢这些猫咪，请给 TokenCats 点个 ⭐ Star。
</p>
