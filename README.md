# Command Island · 命令岛

[中文](#中文) · [English](#english)

![Command Island Vim training](docs/images/command-island-vim.jpg)

## 中文

命令岛是一款原生 macOS 命令练习游戏：在限时任务、逐层提示和即时反馈中，把 Vim、`grep`、`sed`、`awk` 从“看得懂”练成“下意识会用”。

### 功能

- 30 个可交互任务：18 个 Vim 任务，`grep`、`sed`、`awk` 各 4 个任务
- Vim 移动与编辑：`h/j/k/l`、`0/^/$`、`gg/G`、`w/b/e`、`x/dd/D/dw`、`yy/p/u`
- 首次操作开始倒计时，最后 10 秒进入紧迫状态，超时后可以重试或切换为不计时练习
- 三层渐进提示、XP、完成动画、声音反馈和持久化进度
- 按命令统计尝试次数、成功率、平均耗时、最佳耗时和超时次数
- 自动识别薄弱命令，并可从训练报告一键回练
- `grep`、`sed`、`awk` 在临时离线沙盒中真实执行，不会修改你的文件

### 快速开始

要求：macOS 14 或更高版本，Swift 6 / Xcode 16 或更高版本。

```bash
git clone https://github.com/dingaiminGIT/command-island.git
cd command-island
./script/build_and_run.sh
```

应用会构建到 `dist/CommandIsland.app` 并自动启动。

### 验证

```bash
./script/check.sh
./script/build_and_run.sh --verify
```

核心检查会直接编译应用正在使用的 Vim 引擎、课程数据和安全命令执行器，并在临时沙盒中实际执行全部 Shell 课程的标准解法。

### 安全边界

- 每次 Shell 训练都使用独立临时目录，任务结束后自动清理
- 禁止网络访问和任务目录外写入
- 只允许课程所需的文本命令和安全管道
- 拒绝绝对路径、目录逃逸、命令替换以及高风险命令

## English

Command Island is a native macOS game for building command-line muscle memory. It turns Vim, `grep`, `sed`, and `awk` practice into short timed missions with progressive hints, immediate feedback, and performance tracking.

### Features

- 30 interactive missions: 18 for Vim and 4 each for `grep`, `sed`, and `awk`
- Vim motions and edits covering `h/j/k/l`, `0/^/$`, `gg/G`, `w/b/e`, `x/dd/D/dw`, and `yy/p/u`
- Countdown challenges with an urgent final phase, retry flow, and optional untimed practice
- Three-level hints, XP, completion animation, sound feedback, and persistent progress
- Per-command attempts, success rate, average time, best time, and timeout tracking
- Automatic weak-command detection with one-click focused practice
- Real `grep`, `sed`, and `awk` execution inside a temporary offline sandbox

### Quick start

Requirements: macOS 14 or later and Swift 6 / Xcode 16 or later.

```bash
git clone https://github.com/dingaiminGIT/command-island.git
cd command-island
./script/build_and_run.sh
```

The app is built at `dist/CommandIsland.app` and launched automatically.

### Verification

```bash
./script/check.sh
./script/build_and_run.sh --verify
```

The checks compile the same Vim engine, curriculum, and safe command runner used by the app, then execute every canonical Shell lesson solution in an isolated temporary sandbox.

### License

MIT. See [LICENSE](LICENSE).
