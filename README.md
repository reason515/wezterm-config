# WezTerm 配置

个人 Windows WezTerm 配置仓库。

## 包含内容

- `.wezterm.lua`：WezTerm 主配置
  - JetBrains Mono、Noto Sans SC、Nerd Font 与 Emoji 字体回退
  - Molokai 配色、窗口与滚动条设置
  - 常用快捷键及默认三窗格启动布局
  - 默认工作目录 `D:\code`
  - 代理开关：`Ctrl+Shift+P` 一键切换代理环境变量（默认关闭，状态记忆在 `~/.wezterm-proxy-state`）

## 使用方法

WezTerm 默认从用户主目录读取 `~/.wezterm.lua`。将仓库中的配置复制到该位置：

```powershell
Copy-Item .\.wezterm.lua $HOME\.wezterm.lua -Force
```

随后重启 WezTerm，或通过 **Reload Configuration** 重新加载配置。

## 注意事项

- 代理环境变量（`HTTP_PROXY` / `HTTPS_PROXY` / `ALL_PROXY`，指向 `http://127.0.0.1:7897`）默认**不注入**；按 `Ctrl+Shift+P` 开启/关闭。
  - 切换仅影响新启动的进程；已开的 shell 会由配置注入一条命令即时更新（仅当前台是常见 shell 时）。
  - 开关状态保存在 `~/.wezterm-proxy-state`（不在仓库中），重启后保持上次状态。
- 如本机代理端口不同，请修改 `.wezterm.lua` 中的 `PROXY_URL`。

## 维护

修改配置后，请先在本机 WezTerm 中验证，再提交并推送：

```powershell
git add .wezterm.lua README.md
git commit -m "Update WezTerm configuration"
git push
```
