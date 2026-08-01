-- WezTerm Configuration
-- 解决中文/日韩字符显示为乱码的问题：在字体回退链中加入 Noto Sans SC（思源黑体简体）

local wezterm = require("wezterm")

local config = wezterm.config_builder()

-- Ctrl+C 与右键根据当前窗格是否存在选区执行不同操作。
local function has_selection(window, pane)
  return window:get_selection_text_for_pane(pane) ~= ""
end

local copy_or_interrupt = wezterm.action_callback(function(window, pane)
  if has_selection(window, pane) then
    window:perform_action(wezterm.action.CopyTo("Clipboard"), pane)
  else
    -- 没有选区时保留终端 Ctrl+C（例如中断正在运行的 pi agent）。
    window:perform_action(wezterm.action.SendKey { key = "c", mods = "CTRL" }, pane)
  end
end)

local copy_or_paste = wezterm.action_callback(function(window, pane)
  if has_selection(window, pane) then
    window:perform_action(wezterm.action.CopyTo("Clipboard"), pane)
  else
    window:perform_action(wezterm.action.PasteFrom("Clipboard"), pane)
  end
end)

-- ── 字体设置 ──────────────────────────────────────
-- 字体回退链：按顺序查找字形，前面的字体找不到对应字形时自动回退到下一个
config.font = wezterm.font_with_fallback({
  "JetBrains Mono",        -- 主字体：英文/代码
  "Noto Sans SC",          -- 中日韩(CJK)回退：简体中文 → 也覆盖日文/韩文基础字
  "Symbols Nerd Font Mono", -- 图标字体：Nerd Font 符号
  "Noto Color Emoji",      -- Emoji 回退
})

-- 字体大小
config.font_size = 11.0
config.line_height = 0.85

-- 中文字体通常比英文宽，自动调整宽字符的 cell 宽度
config.warn_about_missing_glyphs = false

-- ── 代理开关（CTRL+SHIFT+P 切换）────────────────────
-- 默认关闭；开启后记住上次状态（重启 WezTerm 也保持，状态存于 ~/.wezterm-proxy-state）。
-- 注意：环境变量只对“新启动的进程”生效；已开 shell 的环境不变，
-- 所以切换时会顺便给当前窗格注入一条命令（仅当前台是 shell 时）。
local PROXY_URL = "http://127.0.0.1:7897"
local PROXY_STATE_FILE = wezterm.home_dir .. "/.wezterm-proxy-state"

local function read_proxy_state()
  local f = io.open(PROXY_STATE_FILE, "r")
  if not f then
    return "off" -- 无状态文件 = 默认关闭
  end
  local s = f:read("*l")
  f:close()
  return (s == "off") and "off" or "on"
end

local proxy_state = read_proxy_state()

if proxy_state == "on" then
  config.set_environment_variables = {
    HTTP_PROXY  = PROXY_URL,
    HTTPS_PROXY = PROXY_URL,
    ALL_PROXY   = PROXY_URL,
  }
else
  config.set_environment_variables = {}
end

-- ── 常用设置 ──────────────────────────────────────
-- 初始窗口大小 (列数 × 行数)
config.initial_cols = 130
config.initial_rows = 36

-- 默认启动目录
config.default_cwd = "d:\\code"

-- 颜色方案
config.color_scheme = "Molokai"

-- 注意：本版本 config.colors 是“整体替换”调色板，只设 scrollbar_thumb 一个键
-- 会把 Molokai 全部冲掉（实测背景变白）。因此先取完整 Molokai 调色板，
-- 再覆盖滚动条缩略块颜色，最后整体赋值。
local molokai_palette = wezterm.color.get_builtin_schemes()["Molokai"]
molokai_palette.scrollbar_thumb = "#d7e3ff"  -- 高对比度亮色缩略块，深底上清晰可见
config.colors = molokai_palette

-- 窗口不透明度 (1.0 = 完全不透明)
config.window_background_opacity = 1.0

-- 提升对比度：适当调亮前景文字
config.foreground_text_hsb = {
  hue = 1.0,
  saturation = 1.0,
  brightness = 1.1,
}

-- 窗口装饰：显示标题栏和右上角关闭按钮
config.window_decorations = "TITLE|RESIZE"
-- 原生滚动条位于整个窗口右侧；滚动始终作用于当前聚焦的窗格。
config.enable_scroll_bar = true
-- 增大最小滑块高度，便于在三窗格布局中辨识与拖动。
config.min_scroll_bar_height = "8cell"

-- Tab 栏样式
config.use_fancy_tab_bar = true
config.hide_tab_bar_if_only_one_tab = true

-- 代理开关：CTRL+SHIFT+P 切换。开启/关闭当前窗格（前台是 shell 时）并重载配置，
-- 让之后新建的窗格继承新环境。
local toggle_proxy = wezterm.action_callback(function(window, pane)
  local new_state = (proxy_state == "on") and "off" or "on"
  proxy_state = new_state

  -- 持久化状态，配置重载后保持一致
  local f = io.open(PROXY_STATE_FILE, "w")
  if f then
    f:write(new_state)
    f:close()
  end

  -- 仅当前台进程是常见 shell 时才注入命令，避免误输入到 vim/pi/MUD 等程序
  local proc = (pane:get_foreground_process_name() or ""):lower()
  local cmd = nil
  if proc:find("bash") or proc:find("zsh") or proc:find("sh.exe") then
    if new_state == "on" then
      cmd = "export HTTP_PROXY=" .. PROXY_URL .. " HTTPS_PROXY=" .. PROXY_URL .. " ALL_PROXY=" .. PROXY_URL .. " && echo '[proxy] ON'"
    else
      cmd = "unset HTTP_PROXY HTTPS_PROXY ALL_PROXY && echo '[proxy] OFF'"
    end
  elseif proc:find("pwsh") or proc:find("powershell") then
    if new_state == "on" then
      cmd = "$env:HTTP_PROXY='" .. PROXY_URL .. "'; $env:HTTPS_PROXY='" .. PROXY_URL .. "'; $env:ALL_PROXY='" .. PROXY_URL .. "'; Write-Host '[proxy] ON'"
    else
      cmd = "Remove-Item Env:HTTP_PROXY,Env:HTTPS_PROXY,Env:ALL_PROXY -ErrorAction SilentlyContinue; Write-Host '[proxy] OFF'"
    end
  elseif proc:find("cmd.exe") then
    if new_state == "on" then
      cmd = "set HTTP_PROXY=" .. PROXY_URL .. " && set HTTPS_PROXY=" .. PROXY_URL .. " && set ALL_PROXY=" .. PROXY_URL .. " && echo [proxy] ON"
    else
      cmd = "set HTTP_PROXY= && set HTTPS_PROXY= && set ALL_PROXY= && echo [proxy] OFF"
    end
  end

  if cmd then
    window:perform_action(wezterm.action.SendString(cmd .. "\r"), pane)
  else
    window:toast_notification(
      "代理",
      (new_state == "on") and "已开启（当前前台程序非 shell，仅新窗格生效）"
                              or "已关闭（当前前台程序非 shell，仅新窗格生效）"
    )
  end

  -- 重载配置，使新窗格继承新的代理环境
  wezterm.reload_configuration()
end)

-- 快捷键
config.keys = {
  -- 有选区时 Ctrl+C 复制；没有选区时将 Ctrl+C 发送给当前进程（中断）。
  { key = "c", mods = "CTRL", action = copy_or_interrupt },
  -- Ctrl+V 粘贴
  { key = "v", mods = "CTRL", action = wezterm.action.PasteFrom("Clipboard") },
  -- 全屏切换
  { key = "F11", action = wezterm.action.ToggleFullScreen },
  -- 滚动当前聚焦窗格的回滚历史（每个窗格独立保存）
  { key = "PageUp", mods = "SHIFT", action = wezterm.action.ScrollByPage(-1) },
  { key = "PageDown", mods = "SHIFT", action = wezterm.action.ScrollByPage(1) },
  -- 拆分窗格：Alt+8 左右分 / Alt+9 上下分（注意：SplitPane 用 Up/Down）
  { key = "8", mods = "ALT", action = wezterm.action.SplitPane { direction = "Right" } },
  { key = "9", mods = "ALT", action = wezterm.action.SplitPane { direction = "Down" } },
  -- 窗格间切换焦点
  { key = "LeftArrow",  mods = "ALT", action = wezterm.action.ActivatePaneDirection "Left" },
  { key = "RightArrow", mods = "ALT", action = wezterm.action.ActivatePaneDirection "Right" },
  { key = "UpArrow",    mods = "ALT", action = wezterm.action.ActivatePaneDirection "Up" },
  { key = "DownArrow",  mods = "ALT", action = wezterm.action.ActivatePaneDirection "Down" },
  -- Alt+Z 临时放大当前窗格 / Alt+W 关闭当前窗格
  { key = "z", mods = "ALT", action = wezterm.action.TogglePaneZoomState },
  { key = "w", mods = "ALT", action = wezterm.action.CloseCurrentPane { confirm = true } },
  -- CTRL+SHIFT+P 切换代理开/关
  { key = "P", mods = "CTRL|SHIFT", action = toggle_proxy },
}

-- ── 鼠标滚动 ──────────────────────────────────────
-- Alt + 滚轮一次滚动 30 行，仅作用于当前窗格的回滚历史。
-- alt_screen=false 可避免覆盖 vim、less 等全屏程序自身的鼠标行为。
config.mouse_bindings = {
  -- 右键：有选区则复制；无选区时粘贴系统剪贴板，模拟 PowerShell 终端习惯。
  {
    event = { Down = { streak = 1, button = "Right" } },
    mods = "NONE",
    mouse_reporting = false,
    alt_screen = false,
    action = copy_or_paste,
  },
  {
    event = { Down = { streak = 1, button = { WheelUp = 1 } } },
    mods = "ALT",
    alt_screen = false,
    action = wezterm.action.ScrollByLine(-30),
  },
  {
    event = { Down = { streak = 1, button = { WheelDown = 1 } } },
    mods = "ALT",
    alt_screen = false,
    action = wezterm.action.ScrollByLine(30),
  },
}

-- ── 启动布局：窗口模式 + 自动三分屏 ─────────────────────
-- 布局：左 60%（大窗格）｜右半边上下各 50%
-- 注意：当前版本 pane:split 只返回【新窗格】；direction=Right 时新窗格在右边
wezterm.on('gui-startup', function(cmd)
  local tab, pane, window = wezterm.mux.spawn_window(cmd or {})
  if not (pane and window) then
    wezterm.log_error('gui-startup: spawn_window 失败')
    return
  end

  -- 右半边占 40% 宽（左边留 60%，更大）
  local right = pane:split { direction = 'Right', size = 0.4 }
  -- 右半边再上下对半
  if right then
    right:split { direction = 'Bottom', size = 0.5 }
  end

  -- 保持窗口模式，使标题栏及最小化、最大化、关闭按钮可见。
end)

return config
