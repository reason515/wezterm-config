# WezTerm 配置

个人 Windows WezTerm 配置仓库。

## 包含内容

- `.wezterm.lua`：WezTerm 主配置
  - JetBrains Mono、Noto Sans SC、Nerd Font 与 Emoji 字体回退
  - Molokai 配色、窗口与滚动条设置
  - 常用快捷键及默认三窗格启动布局
  - 默认工作目录 `D:\code`

## 使用方法

WezTerm 默认从用户主目录读取 `~/.wezterm.lua`。将仓库中的配置复制到该位置：

```powershell
Copy-Item .\.wezterm.lua $HOME\.wezterm.lua -Force
```

随后重启 WezTerm，或通过 **Reload Configuration** 重新加载配置。

## 注意事项

当前配置会为所有启动的子进程注入本机代理地址 `http://127.0.0.1:7897`。如本机代理端口不同或不需要代理，请修改 `.wezterm.lua` 中的 `set_environment_variables` 配置。

## 维护

修改配置后，请先在本机 WezTerm 中验证，再提交并推送：

```powershell
git add .wezterm.lua README.md
git commit -m "Update WezTerm configuration"
git push
```
