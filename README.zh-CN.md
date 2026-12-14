# 🍀 Clover

[English](README.md) | **简体中文**

在一台 Mac 上同时使用多个 Claude Code 账号，互不干扰。`cl` 用你选择的账号启动 Claude Code，菜单栏面板显示所有账号的额度。

## 为什么用 Clover

**简单**：日常只用五个命令：`cl`、`cl run`、`cl add`、`cl rm`、`cl ls`，外加卸载用的 `cl uninstall`。登录、恢复对话、MCP、插件这些都直接用官方 `claude`，因为 `cl` 会把所有参数原样交给它。

**无副作用**
- 每个账号有自己的登录、设置和 MCP；对话、skills 和 `CLAUDE.md` 共用 `main` 的，一个账号停下的对话，另一个账号可以接着聊。多个账号可以同时运行，甚至可以在同一个目录里。
- Clover 从不修改 Claude Code 的文件，只在其他账号里放指向 `main` 的 skills、`CLAUDE.md` 和对话的链接。唯一会挪动的，是账号以前自己存的对话：一次性移进 `main`。
- 不读取、不保存、不刷新任何 token，Clover 自己也不发送任何请求。登录和查询额度都通过官方 `claude` 完成。
- 没有常驻进程，不在后台轮询，不改你的 shell 配置。除了 macOS 为每个 App 记录的偏好设置，Clover 不保存任何自己的数据，`cl uninstall` 会清除它添加的一切。

**体积小**

| | 实测 |
| --- | --- |
| 下载大小 | 815 KB（App 安装后 1.6 MB） |
| 内存占用 | 约 25 MB |
| 面板关闭时的 CPU | 约 0% |
| `cl` 在 Claude Code 启动前增加的耗时 | 约 7 ms，之后直接「变成」`claude`，不留下任何进程 |
| 额度刷新 | 只在打开面板时进行，每分钟最多一次，不消耗 token |

测量环境：Apple Silicon Mac，macOS 26.7，两个账号。

## 系统要求

- **macOS 26（Tahoe）或更高版本**
- **仅支持 Apple Silicon**（M1 及以后的芯片），不支持 Intel Mac
- [Claude Code](https://code.claude.com/docs/en/setup)

## 安装

1. 从 [Releases](https://github.com/Leovenn/clover/releases) 下载 `Clover-<版本>-macos-arm64.zip` 并解压。
2. 把 `Clover.app` 移到「应用程序」文件夹。
3. Clover 没有经过苹果公证，第一次打开时会被 macOS 拦下。先清除一次下载标记，再打开：

   ```sh
   xattr -dr com.apple.quarantine /Applications/Clover.app
   open /Applications/Clover.app
   ```

4. 把 `cl` 命令放到 `PATH` 上：

   ```sh
   mkdir -p ~/.local/bin
   ln -sf /Applications/Clover.app/Contents/MacOS/cl ~/.local/bin/cl
   ```

   `PATH` 里的任何目录都可以。之后更新 App 时，这个链接会自动指向新版本。

如果想校验下载的文件，可以和发布页里的 `.sha256` 文件比对：`shasum -a 256 -c Clover-<版本>-macos-arm64.zip.sha256`。

更新时，用新的 `Clover.app` 替换「应用程序」里的旧版即可。

## 使用

```sh
cl                    # 选择账号，然后启动 Claude Code
cl run work           # 用 work 账号启动 Claude Code
cl run work -c        # 账号名后面的参数原样交给 claude
cl add work           # 添加账号，然后在 Claude Code 里登录（/login）
cl rm work            # 退出该账号的登录，把它的文件夹移到废纸篓
cl ls                 # 列出所有账号
cl uninstall          # 卸载 Clover，并删除 main 以外的所有账号
```

你原来的 `~/.claude` 就是 `main` 账号，直接运行 `claude` 时用的还是它，和以前一样。

每个账号都能看到所有对话：`cl run personal -r` 也会列出用 `work` 开始的对话，知道 ID 时用 `cl run personal -r <ID>`。

## 与 main 共用

每个账号都有 `main` 的 skills 和 `CLAUDE.md`。`cl` 每次启动账号时，会让它链接到 `~/.claude/skills` 和 `~/.claude/CLAUDE.md` 里现有的内容，并去掉 `main` 已经没有的链接。不管用什么工具在 `main` 里增删 skill，其他账号下次启动时都会跟着变。因为是链接，改了内容，所有账号立刻都是新的。

账号自己的同名 skill 或 `CLAUDE.md` 优先于 `main` 的。`skills/synced` 是 Claude Code 为每个登录从 claude.ai 同步下来的，不会共用。

对话存放在 `~/.claude/projects`，每个账号的 `projects` 都是指向它的链接。以前自己存过对话的账号，会在下次启动、且没有 Claude 在该账号上运行时，把对话移进去。如果 `main` 里已有同名文件，保留 `main` 的，账号的那份移到废纸篓；项目记忆的索引 `MEMORY.md` 例外，会把账号的条目补进 `main` 的。

用另一个账号继续对话时，Claude Code 2.1.339 及以上版本会先询问，并可以在副本中继续。换账号后的第一条回复要重建提示缓存，会多用一些新账号的额度；部分模型用不了之前的思考过程，API 会直接略过，不会报错。`/rewind` 的检查点仍留在原来的账号里。

## 菜单栏

点击四叶草，可以查看每个账号的 5 小时额度、本周额度、恢复时间和登录状态。额度在打开面板时刷新，同一个账号每分钟最多刷新一次，不消耗 token。面板关闭时，Clover 不在后台做任何事。

## 工作原理

Claude Code 的所有数据都从 `CLAUDE_CONFIG_DIR` 指定的目录读取，钥匙串里的登录条目也按这个目录命名。Clover 为每个账号准备一个目录 `~/.clover-accounts/<名称>`，启动时为所选账号设置这个变量，并移除 `ANTHROPIC_API_KEY` 这类会顶替账号的变量。

额度来自 `claude -p /usage`，这是一个本地命令，不调用模型。

## 卸载

请运行 `cl uninstall`。它会通过 Claude Code 退出 `main` 以外所有账号的登录，把这些账号的文件夹移到废纸篓，然后删除 App。所有对话都留在 `main` 里。如果直接把 App 拖进废纸篓，这些账号的登录会留在钥匙串里。

## 说明

能否同时使用多个账号，取决于 Anthropic 对每个账号的条款，以及你所在组织的规定。Clover 不会提高或合并任何额度，也与 Anthropic 没有关联。

## 许可证

[MIT](LICENSE)
