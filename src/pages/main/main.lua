--
-- @author 寒歌
-- @description VRC快捷 主模块：概览头部 + 搜索 + 分组列表 + 底部导航
--

require "import"
import "android.os.*"
import "android.widget.*"
import "android.view.*"
import "android.content.Intent"
import "android.net.Uri"
import "android.content.Context"
import "android.content.res.ColorStateList"
import "android.graphics.Color"
import "android.graphics.Rect"
import "android.graphics.Bitmap"
import "android.graphics.Canvas"
import "android.graphics.Paint"
import "android.graphics.Path"
import "android.graphics.CornerPathEffect"
import "android.graphics.drawable.BitmapDrawable"
import "android.graphics.drawable.ColorDrawable"
import "android.graphics.drawable.GradientDrawable"
import "android.graphics.drawable.RippleDrawable"
import "android.text.TextUtils"
import "android.text.InputType"
import "android.util.Base64"
import "android.view.animation.DecelerateInterpolator"
import "android.webkit.*"
import "android.R"
import "com.google.android.material.card.MaterialCardView"
import "java.io.BufferedReader"
import "java.io.InputStreamReader"
import "java.lang.Runnable"
import "java.lang.String"
import "java.lang.StringBuilder"
import "java.lang.Thread"
import "java.net.URL"
import "java.net.Proxy"
import "java.net.InetSocketAddress"
import "java.net.Authenticator"
import "java.net.PasswordAuthentication"
import "java.util.concurrent.Executor"
import "org.json.JSONObject"

-- ===== 工具函数 =====
local function dp(v)
  return activity.getResources().getDisplayMetrics().density * v
end

local function drawable(color, radius, strokeColor, strokeW)
  local d = GradientDrawable()
  d.setShape(GradientDrawable.RECTANGLE)
  d.setColor(Color.parseColor(color))
  d.setCornerRadius(dp(radius))
  if strokeColor then d.setStroke(dp(strokeW or 1), Color.parseColor(strokeColor)) end
  return d
end

-- 仅上圆角（底栏用）
local function drawableTop(color, radius)
  local d = GradientDrawable()
  d.setShape(GradientDrawable.RECTANGLE)
  d.setColor(Color.parseColor(color))
  local r = dp(radius)
  d.setCornerRadii({ r, r, r, r, 0, 0, 0, 0 })
  return d
end

local function ripple(color)
  local ok, d = pcall(function()
    return RippleDrawable(ColorStateList.valueOf(Color.parseColor(color)), nil, nil)
  end)
  if ok then return d end
  return nil
end

-- ===== Material 3 Expressive 图标：Path 直绘，不依赖图标字体 / emoji =====
-- 24dp 视口，只使用 M/L/H/V/C/S/Q/T/Z 指令，纯矢量、任意分辨率清晰
local ICON_PATHS = {
  login         = "M11 7L9.6 8.4l2.6 2.6H2v2h10.2l-2.6 2.6L11 17l5-5-5-5zm9 12h-8v2h8c1.1 0 2-.9 2-2V5c0-1.1-.9-2-2-2h-8v2h8v14z",
  package       = "M20 2H4c-1 0-2 .9-2 2v3.01c0 .72.43 1.34 1 1.69V20c0 1.1 1.1 2 2 2h14c.9 0 2-.9 2-2V8.7c.57-.35 1-.97 1-1.69V4c0-1.1-1-2-2-2zm-5 12H9v-2h6v2zm5-7H4V4h16v3z",
  download      = "M12 16l-5-5h3V4h4v7h3l-5 5zm-7 2h14v2H5v-2z",
  phone         = "M15.5 1h-8C6.12 1 5 2.12 5 3.5v17C5 21.88 6.12 23 7.5 23h8c1.38 0 2.5-1.12 2.5-2.5v-17C18 2.12 16.88 1 15.5 1zm-4 21c-.83 0-1.5-.67-1.5-1.5s.67-1.5 1.5-1.5 1.5.67 1.5 1.5-.67 1.5-1.5 1.5zm4.5-4H7V4h9v14z",
  history       = "M13 3c-4.97 0-9 4.03-9 9H1l3.89 3.89.07.14L9 12H6c0-3.87 3.13-7 7-7s7 3.13 7 7-3.13 7-7 7c-1.93 0-3.68-.79-4.94-2.06l-1.42 1.42C8.27 19.99 10.51 21 13 21c4.97 0 9-4.03 9-9s-4.03-9-9-9zm-1 5v5l4.28 2.54.72-1.21-3.5-2.08V8H12z",
  proxy         = "M19 8h-1V5H6v3H5c-1.1 0-2 .9-2 2v6c0 1.1.9 2 2 2h1v3h2v-3h8v3h2v-3h1c1.1 0 2-.9 2-2v-6c0-1.1-.9-2-2-2zM8 6h8v2H8V6zm8 10H8v-4h8v4z",
  status        = "M12 2C6.48 2 2 6.48 2 12s4.48 10 10 10 10-4.48 10-10S17.52 2 12 2zm-2 15l-5-5 1.41-1.41L10 14.17l7.59-7.59L19 8l-9 9z",
  chat          = "M20 2H4c-1.1 0-1.99.9-1.99 2L2 22l4-4h14c1.1 0 2-.9 2-2V4c0-1.1-.9-2-2-2zM6 9h12v2H6V9zm8 5H6v-2h8v2zm4-6H6V6h12v2z",
  description   = "M14 2H6c-1.1 0-1.99.9-1.99 2L4 20c0 1.1.89 2 1.99 2H18c1.1 0 2-.9 2-2V8l-6-6zm2 16H8v-2h8v2zm0-4H8v-2h8v2zm-3-5V3.5L18.5 9H13z",
  campaign      = "M18 11v2h4v-2h-4zm-2 6.61c.96.71 2.21 1.65 3.2 2.39.4-.53.8-1.07 1.2-1.6-.99-.74-2.24-1.68-3.2-2.4-.4.54-.8 1.08-1.2 1.61zM20.4 5.6c-.4-.53-.8-1.07-1.2-1.6-.99.74-2.24 1.68-3.2 2.4.4.53.8 1.07 1.2 1.6.96-.72 2.21-1.65 3.2-2.4zM4 9c-1.1 0-2 .9-2 2v2c0 1.1.9 2 2 2h1v4h2v-4h1l5 3V6L8 9H4zm11.5 3c0-1.33-.58-2.53-1.5-3.35v6.69c.92-.81 1.5-2.01 1.5-3.34z",
  system_update = "M17 1.01L7 1c-1.1 0-2 .9-2 2v18c0 1.1.9 2 2 2h10c1.1 0 2-.9 2-2V3c0-1.1-.9-1.99-2-1.99zM17 19H7V5h10v14zm-1-6h-3V8h-2v5H8l4 4 4-4z",
  chart         = "M5 9.2h3V19H5zM10.6 5h2.8v14h-2.8zm5.6 8H19v6h-2.8z",
  arrow_forward = "M12 4l-1.41 1.41L16.17 11H4v2h12.17l-5.58 5.59L12 20l8-8z",
  arrow_back    = "M20 11H7.83l5.59-5.59L12 4l-8 8 8 8 1.41-1.41L7.83 13H20v-2z",
  open_in_new   = "M19 19H5V5h7V3H5c-1.1 0-2 .9-2 2v14c0 1.1.9 2 2 2h14c1.1 0 2-.9 2-2v-7h-2v7zM14 3v2h3.59l-9.83 9.83 1.41 1.41L19 6.41V10h2V3h-7z",
  content_copy  = "M16 1H4c-1.1 0-2 .9-2 2v14h2V3h12V1zm3 4H8c-1.1 0-2 .9-2 2v14c0 1.1.9 2 2 2h11c1.1 0 2-.9 2-2V7c0-1.1-.9-2-2-2zm0 16H8V7h11v14z",
  close         = "M19 6.41L17.59 5 12 10.59 6.41 5 5 6.41 10.59 12 5 17.59 6.41 19 12 13.41 17.59 19 19 17.59 13.41 12z",
  chevron_right = "M10 6L8.59 7.41 13.17 12l-4.58 4.59L10 18l6-6z",
  search        = "M15.5 14h-.79l-.28-.27C15.41 12.59 16 11.11 16 9.5 16 5.91 13.09 3 9.5 3S3 5.91 3 9.5 5.91 16 9.5 16c1.61 0 3.09-.59 4.23-1.57l.27.28v.79l5 4.99L20.49 19l-4.99-5zm-6 0C7.01 14 5 11.99 5 9.5S7.01 5 9.5 5 14 7.01 14 9.5 11.99 14 9.5 14z",
  home          = "M10 20v-6h4v6h5v-8h3L12 3 2 12h3v8z",
  settings      = "M19.14 12.94c.04-.3.06-.61.06-.94 0-.32-.02-.64-.07-.94l2.03-1.58c.18-.14.23-.41.12-.61l-1.92-3.32c-.12-.22-.37-.29-.59-.22l-2.39.96c-.5-.38-1.03-.7-1.62-.94l-.36-2.54c-.04-.24-.24-.41-.48-.41h-3.84c-.24 0-.43.17-.47.41l-.36 2.54c-.59.24-1.13.57-1.62.94l-2.39-.96c-.22-.08-.47 0-.59.22L2.74 8.87c-.12.21-.08.47.12.61l2.03 1.58c-.05.3-.09.63-.09.94s.02.64.07.94l-2.03 1.58c-.18.14-.23.41-.12.61l1.92 3.32c.12.22.37.29.59.22l2.39-.96c.5.38 1.03.7 1.62.94l.36 2.54c.05.24.24.41.48.41h3.84c.24 0 .44-.17.47-.41l.36-2.54c.59-.24 1.13-.56 1.62-.94l2.39.96c.22.08.47 0 .59-.22l1.92-3.32c.12-.22.07-.47-.12-.61l-2.01-1.58zM12 15.6c-1.98 0-3.6-1.62-3.6-3.6s1.62-3.6 3.6-3.6 3.6 1.62 3.6 3.6-1.62 3.6-3.6 3.6z",
  dark_mode     = "M12 3c-4.97 0-9 4.03-9 9s4.03 9 9 9 9-4.03 9-9c0-.46-.04-.92-.1-1.36-.98 1.37-2.58 2.26-4.4 2.26-2.98 0-5.4-2.42-5.4-5.4 0-1.81.89-3.42 2.26-4.4-.44-.06-.9-.1-1.36-.1z",
  code          = "M9.4 16.6L4.8 12l4.6-4.6L8 6l-6 6 6 6 1.4-1.4zm5.2 0l4.6-4.6-4.6-4.6L16 6l6 6-6 6-1.4-1.4z",
}

-- 解析 SVG path 指令（只覆盖上面用到的指令集）
local function parseIconPath(data)
  local path = Path()
  local i, n = 1, #data
  local cmd = nil
  local cx, cy, sx, sy = 0, 0, 0, 0
  local lastCx, lastCy, lastQx, lastQy = nil, nil, nil, nil
  local lastCmd = ""

  local function skipSep()
    while i <= n do
      local ch = string.sub(data, i, i)
      if ch == " " or ch == "," or ch == "\n" or ch == "\t" or ch == "\r" then
        i = i + 1
      else
        return
      end
    end
  end

  local function readNum()
    skipSep()
    local start = i
    local ch = string.sub(data, i, i)
    if ch == "-" or ch == "+" then i = i + 1 end
    local hasDigit = false
    while i <= n and string.match(string.sub(data, i, i), "%d") do
      i = i + 1
      hasDigit = true
    end
    if string.sub(data, i, i) == "." then
      i = i + 1
      while i <= n and string.match(string.sub(data, i, i), "%d") do
        i = i + 1
        hasDigit = true
      end
    end
    if not hasDigit then
      i = start
      return nil
    end
    return tonumber(string.sub(data, start, i - 1))
  end

  while i <= n do
    skipSep()
    if i > n then break end
    local ch = string.sub(data, i, i)
    if string.match(ch, "%a") then
      cmd = ch
      i = i + 1
    end
    if not cmd then break end

    local rel = (cmd == string.lower(cmd))
    local c = string.upper(cmd)

    if c == "Z" then
      path.close()
      cx, cy = sx, sy
      lastCmd = "Z"
      lastCx, lastCy, lastQx, lastQy = nil, nil, nil, nil
      cmd = nil
    else
      local arity = 2
      if c == "H" or c == "V" then arity = 1
      elseif c == "C" then arity = 6
      elseif c == "S" or c == "Q" then arity = 4
      end

      local first = true
      while i <= n do
        skipSep()
        if i > n then break end
        if string.match(string.sub(data, i, i), "%a") then break end

        local v = {}
        local ok = true
        for k = 1, arity do
          local num = readNum()
          if num == nil then
            ok = false
            break
          end
          v[k] = num
        end
        if not ok then break end

        if c == "M" then
          local x, y = v[1], v[2]
          if rel then x, y = cx + x, cy + y end
          if first then
            path.moveTo(x, y)
            sx, sy = x, y
          else
            path.lineTo(x, y)
          end
          cx, cy = x, y
          lastCmd = "M"
          lastCx, lastCy, lastQx, lastQy = nil, nil, nil, nil
          c = "L"   -- 后续数字隐式为 lineTo
        elseif c == "L" then
          local x, y = v[1], v[2]
          if rel then x, y = cx + x, cy + y end
          path.lineTo(x, y)
          cx, cy = x, y
          lastCmd = "L"
          lastCx, lastCy, lastQx, lastQy = nil, nil, nil, nil
        elseif c == "H" then
          local x = v[1]
          if rel then x = cx + x end
          path.lineTo(x, cy)
          cx = x
          lastCmd = "H"
          lastCx, lastCy, lastQx, lastQy = nil, nil, nil, nil
        elseif c == "V" then
          local y = v[1]
          if rel then y = cy + y end
          path.lineTo(cx, y)
          cy = y
          lastCmd = "V"
          lastCx, lastCy, lastQx, lastQy = nil, nil, nil, nil
        elseif c == "C" then
          local x1, y1, x2, y2, x, y = v[1], v[2], v[3], v[4], v[5], v[6]
          if rel then
            x1, y1 = cx + x1, cy + y1
            x2, y2 = cx + x2, cy + y2
            x, y = cx + x, cy + y
          end
          path.cubicTo(x1, y1, x2, y2, x, y)
          cx, cy = x, y
          lastCx, lastCy = x2, y2
          lastQx, lastQy = nil, nil
          lastCmd = "C"
        elseif c == "S" then
          local x2, y2, x, y = v[1], v[2], v[3], v[4]
          if rel then
            x2, y2 = cx + x2, cy + y2
            x, y = cx + x, cy + y
          end
          local x1, y1
          if (lastCmd == "C" or lastCmd == "S") and lastCx then
            x1, y1 = 2 * cx - lastCx, 2 * cy - lastCy
          else
            x1, y1 = cx, cy
          end
          path.cubicTo(x1, y1, x2, y2, x, y)
          cx, cy = x, y
          lastCx, lastCy = x2, y2
          lastQx, lastQy = nil, nil
          lastCmd = "S"
        elseif c == "Q" then
          local x1, y1, x, y = v[1], v[2], v[3], v[4]
          if rel then
            x1, y1 = cx + x1, cy + y1
            x, y = cx + x, cy + y
          end
          path.quadTo(x1, y1, x, y)
          cx, cy = x, y
          lastQx, lastQy = x1, y1
          lastCx, lastCy = nil, nil
          lastCmd = "Q"
        elseif c == "T" then
          local x, y = v[1], v[2]
          if rel then x, y = cx + x, cy + y end
          local x1, y1
          if (lastCmd == "Q" or lastCmd == "T") and lastQx then
            x1, y1 = 2 * cx - lastQx, 2 * cy - lastQy
          else
            x1, y1 = cx, cy
          end
          path.quadTo(x1, y1, x, y)
          cx, cy = x, y
          lastQx, lastQy = x1, y1
          lastCx, lastCy = nil, nil
          lastCmd = "T"
        end
        first = false
      end
    end
  end
  return path
end

local function hex2rgb(hex)
  hex = string.gsub(hex, "#", "")
  return tonumber(string.sub(hex, 1, 2), 16) or 0,
         tonumber(string.sub(hex, 3, 4), 16) or 0,
         tonumber(string.sub(hex, 5, 6), 16) or 0
end

-- 与白色混合，得到适合深色底的浅色图标色调
local function tintOf(hex, amount)
  local r, g, b = hex2rgb(hex)
  local f = function(v) return math.floor(v + (255 - v) * amount + 0.5) end
  return string.format("#%02X%02X%02X", f(r), f(g), f(b))
end

-- 与黑色混合，得到适合浅色底的深色图标色调
local function shadeOf(hex, amount)
  local r, g, b = hex2rgb(hex)
  local f = function(v) return math.floor(v * (1 - amount) + 0.5) end
  return string.format("#%02X%02X%02X", f(r), f(g), f(b))
end

local iconCache = {}
local function iconDrawable(name, sizeDp, colorHex)
  local data = ICON_PATHS[name]
  if not data then return nil end
  local key = name .. "|" .. tostring(sizeDp) .. "|" .. colorHex
  local cached = iconCache[key]
  if cached then
    return BitmapDrawable(activity.getResources(), cached)
  end

  local ok, bmp = pcall(function()
    local dm = activity.getResources().getDisplayMetrics()
    local px = math.max(2, math.floor(sizeDp * dm.density + 0.5))
    local b = Bitmap.createBitmap(px, px, Bitmap.Config.ARGB_8888)
    local canvas = Canvas(b)
    canvas.scale(px / 24, px / 24)

    local paint = Paint()
    paint.setAntiAlias(true)
    paint.setColor(Color.parseColor(colorHex))
    pcall(function() paint.setPathEffect(CornerPathEffect(1.1)) end)
    canvas.drawPath(parseIconPath(data), paint)

    b.setDensity(dm.densityDpi)
    return b
  end)
  if not ok or not bmp then return nil end
  iconCache[key] = bmp
  return BitmapDrawable(activity.getResources(), bmp)
end

-- 往 LinearLayout 里放一个尺寸精确的图标
local function addIcon(parent, name, sizeDp, colorHex)
  local dr = iconDrawable(name, sizeDp, colorHex)
  if not dr then return nil end
  local iv = ImageView(activity)
  iv.setImageDrawable(dr)
  parent.addView(iv, LinearLayout.LayoutParams(dp(sizeDp), dp(sizeDp)))
  return iv
end

local function openUrl(url)
  if openLocalBrowser then
    openLocalBrowser(url)
  else
    Toast.makeText(activity, "内置浏览器尚未就绪", Toast.LENGTH_SHORT).show()
  end
end

local function openExternalBrowser(url)
  local ok = pcall(function()
    activity.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
  end)
  if not ok then
    Toast.makeText(activity, "未找到可打开该链接的浏览器", Toast.LENGTH_SHORT).show()
  end
end

local function copyText(str)
  activity.getSystemService(Context.CLIPBOARD_SERVICE).setText(str)
  Toast.makeText(activity, "链接已复制", Toast.LENGTH_SHORT).show()
end

-- selectTab 在后面定义，这里先声明供列表行引用
local selectTab
-- 本地详情页导航（后面定义）
local openDetail, goBackLocal
-- 应用内置浏览器（后面定义）
local openLocalBrowser, closeLocalBrowser
-- 更新弹窗与代理设置（后面定义）
local closeUpdateDialog, checkForUpdate
local closeNoticeDialog, showNoticeDialog, maybeShowNoticeDialog
local closeProxyDialog, openProxyDialog, testProxyConnection
local readProxyConfig, applyWebViewProxy
-- 当前详情页内嵌网页视图
local activeWebView = nil

-- ===== 中国传统色板：玄墨天青 / 宣纸黛蓝 =====
local PALETTES = {
  dark = {
    dark             = true,
    surface          = "#17161A",
    surfaceContainer = "#232128",
    outlineVariant   = "#3A3642",
    divider          = "#2E2B33",
    primary          = "#A9CBD6",
    onSurface        = "#F5EFE3",
    onSurfaceVar     = "#D6ECF0",
    onPrimary        = "#22343B",
    activeIndicator  = "#425066",
    headerFrom       = "#2E2B33",
    headerTo         = "#425066",
    rippleTint       = "#33A9CBD6",
    badgeBg          = "#33A9CBD6",
    chipAlpha        = "33",
    weakChipAlpha    = "26",
    weakTitle        = "#8A9B9E",
    weakChip         = "#D6ECF0",
    weakTagBg        = "#35323B",
    weakTagText      = "#D6ECF0",
    iconMuted        = "#75878A",
    hint             = "#75878A",
    faint            = "#75878A",
    onPrimaryRipple  = "#3322343B",
    switchOffTrack   = "#35323B",
    switchOffThumb   = "#D6ECF0",
  },
  light = {
    dark             = false,
    surface          = "#FBF6EA",
    surfaceContainer = "#F2ECDE",
    outlineVariant   = "#C9BFAC",
    divider          = "#E4DAC8",
    primary          = "#425066",
    onSurface        = "#2C2A2E",
    onSurfaceVar     = "#5A574F",
    onPrimary        = "#FFFBF0",
    activeIndicator  = "#D9E4E6",
    headerFrom       = "#D9E4E6",
    headerTo         = "#FBF6EA",
    rippleTint       = "#1F425066",
    badgeBg          = "#1F425066",
    chipAlpha        = "1F",
    weakChipAlpha    = "14",
    weakTitle        = "#6B6459",
    weakChip         = "#82796A",
    weakTagBg        = "#E9DFC9",
    weakTagText      = "#5A574F",
    iconMuted        = "#82796A",
    hint             = "#82796A",
    faint            = "#82796A",
    onPrimaryRipple  = "#33FFFBF0",
    switchOffTrack   = "#E4DAC8",
    switchOffThumb   = "#82796A",
  },
}

-- 主题色（品牌色）方案：index 1 为默认天青，保持原色板；其余覆盖品牌字段
local THEME_COLORS = {
  { name = "天青", light = "#425066", dark = "#A9CBD6" },
  { name = "朱红", light = "#A62E32", dark = "#E89598" },
  { name = "黛绿", light = "#3E7D4F", dark = "#95C7A2" },
  { name = "靛蓝", light = "#2E5C8A", dark = "#9EC2E8" },
  { name = "紫棠", light = "#6A4C93", dark = "#C4A9E0" },
}
-- 保存原始色板，切换主题色时先还原再覆盖，避免多次叠加
local ORIGINAL_PALETTES = { light = {}, dark = {} }
for k, v in pairs(PALETTES.light) do ORIGINAL_PALETTES.light[k] = v end
for k, v in pairs(PALETTES.dark) do ORIGINAL_PALETTES.dark[k] = v end

-- 主题模式偏好：0=跟随系统 1=浅色 2=暗色。切换后整页重建，所有视图使用新色板
local THEME_PREF = "vrc_settings"
local function readThemeMode()
  local ok, v = pcall(function()
    local p = activity.getSharedPreferences(THEME_PREF, 0)
    if p.contains("themeMode") then return p.getInt("themeMode", 1) end
    -- 兼容旧版暗黑模式偏好：原先开启暗色则迁移为暗色，否则浅色
    local old = p.getInt("darkMode", 0)
    return (tonumber(old) or 0) ~= 0 and 2 or 1
  end)
  if ok and v ~= nil then
    local n = tonumber(v)
    if n ~= nil and n >= 0 and n <= 2 then return math.floor(n) end
  end
  return 1
end
local function writeThemeMode(v)
  pcall(function()
    local p = activity.getSharedPreferences(THEME_PREF, 0)
    p.edit().putInt("themeMode", v).apply()
  end)
end
local function readThemeColor()
  local ok, v = pcall(function()
    local p = activity.getSharedPreferences(THEME_PREF, 0)
    return p.getInt("themeColor", 1)
  end)
  if ok and v ~= nil then
    local n = tonumber(v)
    if n ~= nil and n >= 1 and n <= #THEME_COLORS then return math.floor(n) end
  end
  return 1
end
local function writeThemeColor(v)
  pcall(function()
    local p = activity.getSharedPreferences(THEME_PREF, 0)
    p.edit().putInt("themeColor", v).apply()
  end)
end

-- 读取系统当前是否为深色模式（Configuration.UI_MODE_NIGHT_MASK）
local function isSystemDark()
  local ok, conf = pcall(function() return activity.getResources().getConfiguration() end)
  if ok and conf then
    local ok2, uiMode = pcall(function() return conf.uiMode end)
    if ok2 and tonumber(uiMode) then
      local low = tonumber(uiMode) % 64
      local nightBits = low - (low % 16)
      return nightBits == 32
    end
  end
  return false
end

local function resolveDark(mode)
  if mode == 0 then return isSystemDark() end
  if mode == 2 then return true end
  return false
end

local themeMode = readThemeMode()
local themeColorIndex = readThemeColor()

-- 依据当前主题色重建色板：先还原原色，再覆盖品牌字段（深浅两套都刷新）
local function applyPaletteColors(which, isDark)
  local pal = PALETTES[which]
  for k, v in pairs(ORIGINAL_PALETTES[which]) do pal[k] = v end
  if themeColorIndex > 1 then
    local tc = THEME_COLORS[themeColorIndex]
    local primary = isDark and tc.dark or tc.light
    local onPrimary = isDark and "#22343B" or "#FFFBF0"
    local a = isDark and "#33" or "#1F"
    pal.primary = primary
    pal.onPrimary = onPrimary
    pal.rippleTint = a .. string.sub(primary, 2)
    pal.badgeBg = a .. string.sub(primary, 2)
    pal.onPrimaryRipple = "#33" .. string.sub(onPrimary, 2)
    pal.activeIndicator = isDark and shadeOf(primary, 0.45) or tintOf(primary, 0.82)
    if isDark then pal.headerTo = primary end
  end
end

local darkMode = resolveDark(themeMode)
applyPaletteColors("dark", true)
applyPaletteColors("light", false)
local C = PALETTES[darkMode and "dark" or "light"]
local activeTabIndex = 1
local autoCheckDone = false
local buildApp

-- 给品牌色配一个当前主题下可读的图标色
local function accentTint(hex)
  if C.dark then return tintOf(hex, 0.62) end
  return shadeOf(hex, 0.35)
end

local function refreshPalette()
  darkMode = resolveDark(themeMode)
  applyPaletteColors("dark", true)
  applyPaletteColors("light", false)
  C = PALETTES[darkMode and "dark" or "light"]
end

-- 切换主题模式：写偏好 + 换色板 + 重建界面（停留在当前 Tab）
local function applyThemeMode(mode)
  themeMode = mode
  writeThemeMode(mode)
  refreshPalette()
  if buildApp then buildApp() end
end

-- 切换主题色：写偏好 + 换色板 + 重建界面
local function applyThemeColor(index)
  themeColorIndex = index
  writeThemeColor(index)
  refreshPalette()
  if buildApp then buildApp() end
end

-- 系统主题变化时，若处于「跟随系统」则同步刷新
function onConfigurationChanged(newConfig)
  if themeMode == 0 then
    local newDark = isSystemDark()
    if newDark ~= darkMode then
      refreshPalette()
      if buildApp then buildApp() end
    end
  end
end

-- ===== 版本 & 更新检查配置 =====
-- 发布新版本时，这两个值与 app.json 同步修改
local APP_VERSION_CODE = 48
local APP_VERSION_NAME = "0.0.48"
-- 版本清单 JSON 地址；留空则不联网检查。格式：
-- {"versionCode":39,"versionName":"0.0.39","changelog":"更新内容","url":"https://下载地址"}
-- GitHub raw 示例：https://raw.githubusercontent.com/你的用户名/你的仓库/main/update.json
-- jsDelivr 加速示例：https://cdn.jsdelivr.net/gh/你的用户名/你的仓库@main/update.json
local UPDATE_URL = "https://cdn.jsdelivr.net/gh/dajieyu/vrc-kuaijie-config@main/update.json"
-- 本地清单优先读取（方便内测/离线分发），不存在时自动忽略
local UPDATE_LOCAL_FILE = "/sdcard/Download/vrc_update.json"
-- 启动时联网检查的最短间隔（小时）
local UPDATE_INTERVAL_HOURS = 6

-- ===== 公告弹窗配置 =====
-- 改动公告内容时递增 NOTICE_VERSION，老用户即可再次收到弹窗提醒
local NOTICE_VERSION = 4
local NOTICE_TITLE = "VRC快捷 使用公告"
local NOTICE_LINES = {
  "链接需要梯子才可进入",
  "下载页已新增安卓 / iOS / VR 三大平台最新版 VRChat 安装包入口。",
  "设置页支持跟随系统 / 浅色 / 暗色主题与主题色切换。",
}
-- 远程公告 JSON 地址（GitHub raw / jsDelivr）；留空则不联网，仅用本地/内置公告
-- 格式：{"version":1,"title":"公告标题","lines":["第一条","第二条"]}
-- GitHub raw 示例：https://raw.githubusercontent.com/你的用户名/你的仓库/main/notice.json
-- jsDelivr 加速示例：https://cdn.jsdelivr.net/gh/你的用户名/你的仓库@main/notice.json
local NOTICE_URL = "https://cdn.jsdelivr.net/gh/dajieyu/vrc-kuaijie-config@main/notice.json"
-- 本地公告覆盖文件（可选）：{"version":1,"title":"公告标题","lines":["第一条","第二条"]}
local NOTICE_LOCAL_FILE = "/sdcard/Download/vrc_notice.json"
-- 本地 URL 覆盖文件（可选，改地址不用重新打包）：
-- {"noticeUrl":"...","updateUrl":"..."} 放在 /sdcard/Download/vrc_config.json
local REMOTE_CONFIG_FILE = "/sdcard/Download/vrc_config.json"
-- 意见反馈联系地址（GitHub 主页）
local FEEDBACK_URL = "https://github.com/dajieyu"

-- ===== 首页隐藏的分组（各自有独立 Tab）=====
local HOME_HIDE = {
  ["下载渠道"] = true,
  ["日志·状态"] = true,
  ["代注册"]   = true,
}
-- 键要和 groups 里 name 字段逐字一致，加分组/删分组时同步改这里

-- ===== 分组数据：改链接/加链接只动这里 =====
-- note 是本地详情页里展示的说明文字
local groups = {
  { name = "官方入口", color = "C3272B", items = {
    { icon = "login", title = "官网登录", desc = "账号登录 / 注册", tag = "官网", color = "065279",
      note = "在 VRChat 官网登录账号，可管理个人资料、好友与 VRC+ 订阅等。",
      url = "https://vrchat.com/home/login" },
  }},
  { name = "下载渠道", color = "3E7D4F", items = {
    { icon = "package", title = "APKCombo", desc = "第三方安卓包", tag = "安卓", color = "3E7D4F",
      note = "第三方 APK 下载站，提供 VRChat 安卓安装包，适合无法访问 Google Play 时使用。",
      url = "https://apkcombo.com/zh/vrchat/com.vrchat.mobile.playstore/" },
    { icon = "download", title = "APKPure", desc = "第三方 Beta 包", tag = "安卓", color = "3E7D4F",
      note = "第三方 APK 下载站，提供 VRChat Beta 安装包，可试用测试版本。",
      url = "https://apkpure.com/cn/vrchat-beta/com.vrchat.mobile.playstore" },
  }},
  { name = "日志·状态", color = "065279", items = {
    { icon = "history", title = "版本日志", desc = "官方更新内容", tag = "日志", color = "955539",
      note = "VRChat 官方文档的版本更新日志，查看新功能与修复内容。",
      url = "https://docs.vrchat.com/docs/vrchat-202613p1" },
    { icon = "status", title = "服务状态", desc = "实时运行监控", tag = "状态", color = "2F6B5F",
      note = "VRChat 官方状态页，实时查看服务器与各项服务的运行情况。",
      url = "https://status.vrchat.com/" },
  }},
  { name = "代注册", color = "8C4356", items = {
    { icon = "chat", title = "QQ联系", desc = "阅读须知并联系", tag = "QQ", color = "8C4356",
      note = "代注册流程与注意事项见下方文档，建议先阅读再通过 QQ 联系。",
      url = "https://docs.qq.com/doc/DSk5US05hZGRTd3hP",
      contactUrl = "https://qm.qq.com/q/TmgHvHx2a4" },
  }},
  { name = "推广", color = "75878A", items = {
    { icon = "campaign", title = "广告位招租", desc = "联系提供有效链接", tag = "推广", color = "425066", weak = true,
      note = "提供有效的推广链接即可合作展示。" },
  }},
}

local total = 0
for _, g in ipairs(groups) do total = total + #g.items end

-- ===== 头部渐变 =====
local headerBg = GradientDrawable()
headerBg.setOrientation(GradientDrawable.Orientation.LEFT_RIGHT)
headerBg.setColors({ Color.parseColor(C.headerFrom), Color.parseColor(C.headerTo) })
headerBg.setCornerRadius(dp(24))

-- ===== 主布局：主界面 + 本地详情页浮层 =====
-- 界面构建整体放在 buildApp 里：主题切换时重新执行，按新色板重建全部视图
buildApp = function()
  -- 重建时同步头部渐变（色板可能已切换）
  headerBg.setColors({ Color.parseColor(C.headerFrom), Color.parseColor(C.headerTo) })

  local layout = {
  FrameLayout,
  layout_width = "fill",
  layout_height = "fill",
  backgroundColor = C.surface,

  -- 主界面
  {
    LinearLayout,
    id = "mainRoot",
    layout_width = "fill",
    layout_height = "fill",
    orientation = 1,
    backgroundColor = C.surface,

    -- 内容区：四个页面叠在一个 FrameLayout 里，切 tab 就切可见性
    {
      FrameLayout,
      id = "pageHost",
      layout_width = "fill",
      layout_height = "0dp",
      layout_weight = 1,
      -- 首页
      {
        ScrollView, id = "page1", layout_width = "fill", layout_height = "fill",
        {
          LinearLayout, id = "page1Ll", layout_width = "fill",
          layout_height = "wrap", orientation = 1,
          paddingLeft = "16dp", paddingRight = "16dp",
          paddingTop = "16dp", paddingBottom = "24dp",
        },
      },
      -- 下载
      {
        ScrollView, id = "page2", layout_width = "fill", layout_height = "fill",
        visibility = "gone",
        {
          LinearLayout, id = "page2Ll", layout_width = "fill",
          layout_height = "wrap", orientation = 1,
          paddingLeft = "16dp", paddingRight = "16dp",
          paddingTop = "18dp", paddingBottom = "24dp",
        },
      },
      -- 状态
      {
        ScrollView, id = "page3", layout_width = "fill", layout_height = "fill",
        visibility = "gone",
        {
          LinearLayout, id = "page3Ll", layout_width = "fill",
          layout_height = "wrap", orientation = 1,
          paddingLeft = "16dp", paddingRight = "16dp",
          paddingTop = "18dp", paddingBottom = "24dp",
        },
      },
      -- 设置
      {
        ScrollView, id = "page4", layout_width = "fill", layout_height = "fill",
        visibility = "gone",
        {
          LinearLayout, id = "page4Ll", layout_width = "fill",
          layout_height = "wrap", orientation = 1,
          paddingLeft = "16dp", paddingRight = "16dp",
          paddingTop = "18dp", paddingBottom = "24dp",
        },
      },
    },

    -- 底栏（上圆角容器）
    {
      LinearLayout,
      id = "bottomBar",
      layout_width = "fill",
      layout_height = "wrap",
      orientation = 0,
      background = drawableTop(C.surfaceContainer, 22),
      paddingLeft = "8dp", paddingRight = "8dp",
      paddingTop = "6dp", paddingBottom = "8dp",
    },
  },

  -- 本地详情页容器：盖住主界面（含底栏）
  {
    FrameLayout,
    id = "overlayHost",
    layout_width = "fill",
    layout_height = "fill",
    visibility = "gone",
    clickable = true,
    focusable = true,
    focusableInTouchMode = true,
  },

  -- 更新弹窗容器：带遮罩
  {
    FrameLayout,
    id = "dialogHost",
    layout_width = "fill",
    layout_height = "fill",
    visibility = "gone",
    backgroundColor = "#99000000",
    clickable = true,
    focusable = true,
    focusableInTouchMode = true,
  },

  -- 内置浏览器：最上层，所有网页链接都在应用内打开
  {
    FrameLayout,
    id = "browserHost",
    layout_width = "fill",
    layout_height = "fill",
    visibility = "gone",
    backgroundColor = C.surface,
    clickable = true,
    focusable = true,
    focusableInTouchMode = true,
  },
}

activity.setContentView(loadlayout(layout))

-- 窗口底色从一开始就压成深色，IME / 布局过渡帧不会露出白底
pcall(function()
  local win = activity.getWindow()
  win.setBackgroundDrawable(ColorDrawable(Color.parseColor(C.surface)))
  win.getDecorView().setBackgroundColor(Color.parseColor(C.surface))
end)

-- ===== 列表行：图标 + 标题/描述 + 标签 + 箭头 =====
local function buildRow(item, group, keepLongPress)
  local weak = item.weak
  local row = LinearLayout(activity)
  row.setOrientation(0)
  row.setGravity(Gravity.CENTER_VERTICAL)
  row.setPadding(dp(14), dp(11), dp(14), dp(11))
  row.setMinimumHeight(dp(64))
  row.setClickable(true)
  local rd = ripple(C.rippleTint)
  if rd then row.setBackground(rd) end

  -- 左侧图标胶囊
  local chip = LinearLayout(activity)
  chip.setGravity(Gravity.CENTER)
  chip.setBackground(drawable("#" .. (weak and C.weakChipAlpha or C.chipAlpha) .. item.color, 14))
  row.addView(chip, LinearLayout.LayoutParams(dp(44), dp(44)))

  local tint = weak and C.weakChip or accentTint("#" .. item.color)
  if not addIcon(chip, item.icon, 20, tint) then
    -- 绘制失败时的兜底：纯色圆点，不使用 emoji
    local dot = View(activity)
    dot.setBackground(drawable(tint, 100))
    chip.addView(dot, LinearLayout.LayoutParams(dp(8), dp(8)))
  end

  -- 中间标题 + 描述
  local mid = LinearLayout(activity)
  mid.setOrientation(1)
  local mlp = LinearLayout.LayoutParams(0, -2, 1)
  mlp.leftMargin = dp(14)
  row.addView(mid, mlp)

  local title = TextView(activity)
  title.setText(item.title)
  title.setTextSize(15)
  title.setTextColor(Color.parseColor(weak and C.weakTitle or C.onSurface))
  title.getPaint().setFakeBoldText(true)
  title.setSingleLine(true)
  title.setEllipsize(TextUtils.TruncateAt.END)
  mid.addView(title)

  local desc = TextView(activity)
  desc.setText(item.desc)
  desc.setTextSize(12)
  desc.setTextColor(Color.parseColor(C.onSurfaceVar))
  desc.setSingleLine(true)
  desc.setEllipsize(TextUtils.TruncateAt.END)
  local dlp = LinearLayout.LayoutParams(-2, -2)
  dlp.topMargin = dp(3)
  mid.addView(desc, dlp)

  -- 右侧标签（跳转入口无标签）
  if item.tag then
    local tag = TextView(activity)
    tag.setText(item.tag)
    tag.setTextSize(10)
    if weak then
      tag.setTextColor(Color.parseColor(C.weakTagText))
      tag.setBackground(drawable(C.weakTagBg, 100))
    else
      tag.setTextColor(Color.parseColor("#FFFBF0"))
      tag.setBackground(drawable("#" .. item.color, 100))
    end
    tag.setPadding(dp(10), dp(3), dp(10), dp(3))
    local tlp = LinearLayout.LayoutParams(-2, -2)
    tlp.leftMargin = dp(10)
    row.addView(tag, tlp)
  end

  -- 箭头
  local chevDr = iconDrawable("chevron_right", 18, C.iconMuted)
  if chevDr then
    local chev = ImageView(activity)
    chev.setImageDrawable(chevDr)
    local clp = LinearLayout.LayoutParams(dp(18), dp(18))
    clp.leftMargin = dp(8)
    row.addView(chev, clp)
  end

  row.onClick = function(v)
    if item.jump then
      if selectTab then selectTab(item.jump) end
      return
    end
    if item.url and openDetail then openDetail(item, group) end
  end
  row.onLongClick = function(v)
    if not item.url then return false end
    copyText(item.url)
    return true
  end

  return row
end

-- ===== 分组渲染：标题 + 圆角卡片（行间内缩分隔线）=====
local function buildGroup(parent, g, track, hideTitle)
  local header = nil
  if not hideTitle then
    header = LinearLayout(activity)
    header.setOrientation(0)
    header.setGravity(Gravity.CENTER_VERTICAL)
    local hlp = LinearLayout.LayoutParams(-1, -2)
    hlp.topMargin = dp(18)
    hlp.bottomMargin = dp(9)
    hlp.leftMargin = dp(2)
    parent.addView(header, hlp)

    local ht = TextView(activity)
    ht.setText(g.name)
    ht.setTextSize(13)
    ht.setTextColor(Color.parseColor(C.onSurface))
    ht.getPaint().setFakeBoldText(true)
    header.addView(ht, LinearLayout.LayoutParams(-2, -2))
  end

  local card = loadlayout({
    MaterialCardView,
    layout_width = "fill",
    layout_height = "wrap",
    cardBackgroundColor = C.surfaceContainer,
    cardElevation = "0dp",
    radius = "20dp",
    strokeColor = C.outlineVariant,
    strokeWidth = "1dp",
  })
  local clp = LinearLayout.LayoutParams(-1, -2)
  if hideTitle then clp.topMargin = dp(16) end   -- 页面标题与卡片之间留白
  parent.addView(card, clp)

  local inner = LinearLayout(activity)
  inner.setOrientation(1)
  card.addView(inner, FrameLayout.LayoutParams(-1, -2))

  local entries = {}
  local prev = nil
  for _, item in ipairs(g.items) do
    local div = nil
    if prev then
      div = View(activity)
      div.setBackgroundColor(Color.parseColor(C.divider))
      local dlp = LinearLayout.LayoutParams(-1, dp(1))
      dlp.leftMargin = dp(72)   -- 与文字左边缘对齐
      inner.addView(div, dlp)
    end

    local row = buildRow(item, g)
    inner.addView(row, LinearLayout.LayoutParams(-1, -2))

    local e = { row = row, divider = div, item = item }
    entries[#entries + 1] = e
    prev = e
  end

  if track then
    track[#track + 1] = { header = header, card = card, name = g.name, entries = entries }
  end

  return header, card
end

-- ===== 首页头部：VRC 徽标 + 标题 =====
local function addHomeHeader()
  local head = LinearLayout(activity)
  head.setOrientation(0)
  head.setGravity(Gravity.CENTER_VERTICAL)
  head.setBackground(headerBg)
  head.setPadding(dp(20), dp(18), dp(20), dp(18))
  local hlp = LinearLayout.LayoutParams(-1, -2)
  hlp.bottomMargin = dp(14)
  page1Ll.addView(head, hlp)

  local badge = TextView(activity)
  badge.setText("VRC")
  badge.setTextSize(13)
  badge.setTextColor(Color.parseColor(C.primary))
  badge.setGravity(Gravity.CENTER)
  badge.getPaint().setFakeBoldText(true)
  badge.setBackground(drawable(C.badgeBg, 100))
  head.addView(badge, LinearLayout.LayoutParams(dp(48), dp(48)))

  local col = LinearLayout(activity)
  col.setOrientation(1)
  local clp = LinearLayout.LayoutParams(0, -2, 1)
  clp.leftMargin = dp(14)
  head.addView(col, clp)

  local t1 = TextView(activity)
  t1.setText("VRChat 快捷导航")
  t1.setTextSize(19)
  t1.setTextColor(Color.parseColor(C.onSurface))
  t1.getPaint().setFakeBoldText(true)
  col.addView(t1)

end

-- ===== 子页面标题 =====
local function addPageHeader(parent, title, desc)
  local t = TextView(activity)
  t.setText(title)
  t.setTextSize(24)
  t.setTextColor(Color.parseColor(C.onSurface))
  t.getPaint().setFakeBoldText(true)
  local lp = LinearLayout.LayoutParams(-1, -2)
  lp.topMargin = dp(4)
  parent.addView(t, lp)

  local d = TextView(activity)
  d.setText(desc)
  d.setTextSize(12)
  d.setTextColor(Color.parseColor(C.onSurfaceVar))
  local lp2 = LinearLayout.LayoutParams(-1, -2)
  lp2.topMargin = dp(5)
  lp2.bottomMargin = dp(2)
  parent.addView(d, lp2)
end

-- ===== 本地详情页：长按链接项进入，用于查看说明和复制地址 =====
local function makeCard(radius)
  return loadlayout({
    MaterialCardView,
    layout_width = "fill",
    layout_height = "wrap",
    cardBackgroundColor = C.surfaceContainer,
    cardElevation = "0dp",
    radius = radius .. "dp",
    strokeColor = C.outlineVariant,
    strokeWidth = "1dp",
  })
end

local function addSectionHeader(parent, text, color)
  local head = LinearLayout(activity)
  head.setOrientation(0)
  head.setGravity(Gravity.CENTER_VERTICAL)
  local hlp = LinearLayout.LayoutParams(-1, -2)
  hlp.topMargin = dp(20)
  hlp.bottomMargin = dp(9)
  hlp.leftMargin = dp(2)
  parent.addView(head, hlp)

  local tv = TextView(activity)
  tv.setText(text)
  tv.setTextSize(13)
  tv.setTextColor(Color.parseColor(C.onSurface))
  tv.getPaint().setFakeBoldText(true)
  head.addView(tv, LinearLayout.LayoutParams(-2, -2))
end

local function detailButton(label, filled, onClick)
  local bg
  if filled then
    bg = RippleDrawable(
      ColorStateList.valueOf(Color.parseColor(C.onPrimaryRipple)),
      drawable(C.primary, 18),
      drawable(C.primary, 18))
  else
    bg = RippleDrawable(
      ColorStateList.valueOf(Color.parseColor(C.rippleTint)),
      drawable("#00000000", 18, C.outlineVariant),
      drawable("#FFFFFFFF", 18))
  end

  local btn = LinearLayout(activity)
  btn.setGravity(Gravity.CENTER)
  btn.setClickable(true)
  btn.setBackground(bg)

  local t = TextView(activity)
  t.setText(label)
  t.setTextSize(15)
  t.setTextColor(Color.parseColor(filled and C.onPrimary or C.onSurface))
  t.getPaint().setFakeBoldText(true)
  btn.addView(t)

  btn.onClick = onClick
  return btn
end

local function smallPill(label)
  local t = TextView(activity)
  t.setText(label)
  t.setTextSize(12)
  t.setTextColor(Color.parseColor(C.primary))
  t.getPaint().setFakeBoldText(true)
  t.setGravity(Gravity.CENTER)
  t.setPadding(dp(12), dp(7), dp(12), dp(7))
  t.setBackground(drawable(C.badgeBg, 100))
  t.setClickable(true)
  return t
end

local function buildDetailTopBar(item, group, currentUrlGetter, opts)
  local bar = LinearLayout(activity)
  bar.setOrientation(0)
  bar.setGravity(Gravity.CENTER_VERTICAL)
  bar.setPadding(dp(6), dp(6), dp(8), dp(6))
  bar.setBackgroundColor(Color.parseColor(C.surface))

  local function iconButton(iconName, desc)
    local btn = LinearLayout(activity)
    btn.setGravity(Gravity.CENTER)
    btn.setClickable(true)
    btn.setBackground(RippleDrawable(
      ColorStateList.valueOf(Color.parseColor(C.rippleTint)),
      drawable("#00000000", 100),
      drawable("#FFFFFFFF", 100)))
    btn.setContentDescription(desc)
    addIcon(btn, iconName, 22, C.onSurface)
    return btn
  end

  local function currentUrl()
    if currentUrlGetter then
      local u = currentUrlGetter()
      if u and u ~= "" then return u end
    end
    return item.url
  end

  local back = iconButton("arrow_back", "返回")
  bar.addView(back, LinearLayout.LayoutParams(dp(44), dp(44)))
  back.onClick = function()
    if activeWebView and activeWebView.canGoBack() then
      activeWebView.goBack()
    elseif goBackLocal then
      goBackLocal()
    end
  end

  local col = LinearLayout(activity)
  col.setOrientation(1)
  local clp = LinearLayout.LayoutParams(0, -2, 1)
  clp.leftMargin = dp(4)
  clp.rightMargin = dp(6)
  bar.addView(col, clp)

  local title = TextView(activity)
  title.setText((opts and opts.title) or item.title)
  title.setTextSize(17)
  title.setTextColor(Color.parseColor(C.onSurface))
  title.getPaint().setFakeBoldText(true)
  title.setSingleLine(true)
  title.setEllipsize(TextUtils.TruncateAt.END)
  col.addView(title)

  local sub = TextView(activity)
  sub.setText((opts and opts.sub) or (group.name .. " · " .. item.tag))
  sub.setTextSize(11)
  sub.setTextColor(Color.parseColor(C.onSurfaceVar))
  sub.setSingleLine(true)
  local slp = LinearLayout.LayoutParams(-2, -2)
  slp.topMargin = dp(1)
  col.addView(sub, slp)

  local openBrowserBtn = iconButton("open_in_new", "用浏览器打开")
  bar.addView(openBrowserBtn, LinearLayout.LayoutParams(dp(42), dp(42)))
  openBrowserBtn.onClick = function()
    local u = currentUrl()
    if u and u ~= "" then openExternalBrowser(u) end
  end

  local copyBtn = iconButton("content_copy", "复制链接")
  bar.addView(copyBtn, LinearLayout.LayoutParams(dp(42), dp(42)))
  copyBtn.onClick = function()
    local u = currentUrl()
    if u and u ~= "" then copyText(u) end
  end

  return bar
end

local function buildDetailPage(item, group, opts)
  local page = LinearLayout(activity)
  page.setOrientation(1)
  page.setBackgroundColor(Color.parseColor(C.surface))

  local currentWeb = nil
  local function getCurrentUrl()
    if currentWeb then
      local u = currentWeb.getUrl()
      if u and u ~= "" then return u end
    end
    return item.url
  end

  page.addView(buildDetailTopBar(item, group, getCurrentUrl, opts), LinearLayout.LayoutParams(-1, -2))

  local scroll = ScrollView(activity)
  scroll.setFillViewport(true)
  page.addView(scroll, LinearLayout.LayoutParams(-1, 0, 1))

  local content = LinearLayout(activity)
  content.setOrientation(1)
  content.setPadding(dp(16), dp(4), dp(16), dp(28))
  scroll.addView(content, FrameLayout.LayoutParams(-1, -2))

  -- 头部信息卡
  local hero = makeCard(24)
  content.addView(hero, LinearLayout.LayoutParams(-1, -2))

  local heroInner = LinearLayout(activity)
  heroInner.setOrientation(1)
  heroInner.setPadding(dp(20), dp(20), dp(20), dp(20))
  hero.addView(heroInner, FrameLayout.LayoutParams(-1, -2))

  local head = LinearLayout(activity)
  head.setOrientation(0)
  head.setGravity(Gravity.CENTER_VERTICAL)
  heroInner.addView(head, LinearLayout.LayoutParams(-1, -2))

  local chip = LinearLayout(activity)
  chip.setGravity(Gravity.CENTER)
  chip.setBackground(drawable("#" .. C.chipAlpha .. item.color, 18))
  head.addView(chip, LinearLayout.LayoutParams(dp(56), dp(56)))

  local heroTint = accentTint("#" .. item.color)
  if not addIcon(chip, item.icon, 26, heroTint) then
    local dot = View(activity)
    dot.setBackground(drawable(heroTint, 100))
    chip.addView(dot, LinearLayout.LayoutParams(dp(10), dp(10)))
  end

  local hcol = LinearLayout(activity)
  hcol.setOrientation(1)
  local hclp = LinearLayout.LayoutParams(0, -2, 1)
  hclp.leftMargin = dp(16)
  head.addView(hcol, hclp)

  local htitle = TextView(activity)
  htitle.setText(item.title)
  htitle.setTextSize(22)
  htitle.setTextColor(Color.parseColor(C.onSurface))
  htitle.getPaint().setFakeBoldText(true)
  htitle.setSingleLine(true)
  htitle.setEllipsize(TextUtils.TruncateAt.END)
  hcol.addView(htitle)

  local hdesc = TextView(activity)
  hdesc.setText(item.desc)
  hdesc.setTextSize(13)
  hdesc.setTextColor(Color.parseColor(C.onSurfaceVar))
  local hdlp = LinearLayout.LayoutParams(-2, -2)
  hdlp.topMargin = dp(4)
  hcol.addView(hdesc, hdlp)

  local meta = LinearLayout(activity)
  meta.setOrientation(0)
  meta.setGravity(Gravity.CENTER_VERTICAL)
  local mlp = LinearLayout.LayoutParams(-1, -2)
  mlp.topMargin = dp(16)
  heroInner.addView(meta, mlp)

  local tag = TextView(activity)
  tag.setText(item.tag)
  tag.setTextSize(10)
  tag.setTextColor(Color.parseColor("#FFFBF0"))
  tag.setBackground(drawable("#" .. item.color, 100))
  tag.setPadding(dp(10), dp(3), dp(10), dp(3))
  meta.addView(tag)

  local gname = TextView(activity)
  gname.setText("·  " .. group.name)
  gname.setTextSize(11)
  gname.setTextColor(Color.parseColor(C.onSurfaceVar))
  local glp = LinearLayout.LayoutParams(-2, -2)
  glp.leftMargin = dp(8)
  meta.addView(gname, glp)

  -- 网页内容：直接在二级页内访问
  addSectionHeader(content, "网页内容", "#" .. item.color)
  local webCard = makeCard(20)
  content.addView(webCard, LinearLayout.LayoutParams(-1, -2))

  local webInner = LinearLayout(activity)
  webInner.setOrientation(1)
  webCard.addView(webInner, FrameLayout.LayoutParams(-1, -2))

  local progress = ProgressBar(activity, nil, R.attr.progressBarStyleHorizontal)
  progress.setMax(100)
  progress.setProgress(0)
  progress.setVisibility(View.GONE)
  pcall(function()
    progress.setProgressTintList(ColorStateList.valueOf(Color.parseColor(C.primary)))
  end)
  webInner.addView(progress, LinearLayout.LayoutParams(-1, dp(3)))

  -- 视口裁切：扩大 WebView 视口并偏移，让网页自带的顶部/底部固定工具栏落在裁切框之外
  -- （腾讯文档等把「APP内打开/登录」与底部编辑条 fixed 在视口上下边缘，不依赖 JS 即可隐藏）
  local VIEW_H = dp(420)
  local TOP_CUT = dp(46)
  local BOTTOM_CUT = dp(76)
  local webClip = FrameLayout(activity)
  webClip.setClipChildren(true)
  webClip.setClipToPadding(true)
  webInner.addView(webClip, LinearLayout.LayoutParams(-1, VIEW_H))

  local web = WebView(activity)
  web.setBackgroundColor(Color.parseColor(C.surface))
  local wlp = FrameLayout.LayoutParams(-1, math.floor(VIEW_H + TOP_CUT + BOTTOM_CUT))
  wlp.topMargin = -math.floor(TOP_CUT)
  webClip.addView(web, wlp)
  -- 让网页内容在详情页内独立上下滑动：触摸网页时禁止外层 ScrollView 拦截事件
  pcall(function()
    web.setVerticalScrollBarEnabled(true)
    web.setHorizontalScrollBarEnabled(false)
    web.setOnTouchListener({
      onTouch = function(v, event)
        pcall(function()
          local parent = v.getParent()
          while parent do
            parent.requestDisallowInterceptTouchEvent(true)
            parent = parent.getParent()
          end
        end)
        return false
      end,
    })
  end)
  currentWeb = web
  activeWebView = web

  local settings = web.getSettings()
  settings.setJavaScriptEnabled(true)
  settings.setDomStorageEnabled(true)
  settings.setDatabaseEnabled(true)
  settings.setSupportZoom(true)
  settings.setBuiltInZoomControls(true)
  settings.setDisplayZoomControls(false)
  settings.setUseWideViewPort(true)
  settings.setLoadWithOverviewMode(true)
  pcall(function() settings.setMixedContentMode(WebSettings.MIXED_CONTENT_NEVER_ALLOW) end)
  settings.setUserAgentString(settings.getUserAgentString() .. " VRCKuaijie/" .. APP_VERSION_NAME)

  pcall(function()
    local cookies = CookieManager.getInstance()
    cookies.setAcceptCookie(true)
    cookies.setAcceptThirdPartyCookies(web, true)
  end)

  -- 高优先级 CSS 覆盖 + 视口 meta 调整 + 贴顶/贴底工具栏打标隐藏
  local INJECT_JS = [=[(function(){if(window.__vrcCleanReady)return;window.__vrcCleanReady=1;var CSS='html,body{margin:0!important;padding:0!important}.vrc-hide-bar{display:none!important;visibility:hidden!important;height:0!important;min-height:0!important;max-height:0!important;padding:0!important;margin:0!important;border:0!important;opacity:0!important;pointer-events:none!important;overflow:hidden!important}body>header,body>footer,[class*="toolbar"],[class*="tool-bar"],[class*="bottombar"],[class*="bottom-bar"],[class*="topbar"],[class*="top-bar"],[class*="app-open"],[class*="download-bar"]{display:none!important;visibility:hidden!important;height:0!important;min-height:0!important;opacity:0!important;pointer-events:none!important;overflow:hidden!important}';var st=document.getElementById('vrc-clean-css');if(!st){st=document.createElement('style');st.id='vrc-clean-css';(document.head||document.documentElement).appendChild(st);}if(st.textContent!==CSS){st.textContent=CSS;}var W=window.innerWidth||document.documentElement.clientWidth;var H=window.innerHeight||document.documentElement.clientHeight;var roots=[document];try{var all=document.querySelectorAll('*');for(var a=0;a<all.length;a++){if(all[a].shadowRoot)roots.push(all[a].shadowRoot);}}catch(e){}var kw=['APP\u5185\u6253\u5F00','\u767B\u5F55\u817E\u8BAF\u6587\u6863','\u5728APP\u5185\u6253\u5F00'];function addHideClass(p){for(var k=0;k<6&&p&&p.parentElement;k++){var pr;try{pr=p.getBoundingClientRect();}catch(ex){break;}if(pr.width>W*0.4&&pr.height>0&&pr.height<190){var cn=p.className||'';if(typeof cn==='string'&&cn.indexOf('vrc-hide-bar')<0){if(cn){p.className=cn+' vrc-hide-bar';}else{p.className='vrc-hide-bar';}}return;}p=p.parentElement;}}function scan(root){var els=root.querySelectorAll('*');for(var i=0;i<els.length;i++){var e=els[i];if(!e.getBoundingClientRect||e.id==='vrc-clean-css')continue;var r;try{r=e.getBoundingClientRect();}catch(ex){continue;}if(r.width<1||r.height<1||r.height>190)continue;var top=r.top<=14&&r.bottom<210;var bot=r.bottom>=H-14&&r.top>H-210;if(!top&&!bot)continue;var cs;try{cs=window.getComputedStyle(e);}catch(ex){continue;}if(!cs)continue;var pos=cs.position;var hit=(pos==='fixed'||pos==='sticky'||pos==='absolute')||e.tagName==='HEADER'||e.tagName==='FOOTER';if(!hit){var t=(e.innerText||e.textContent||'').trim();if(t.length<=40){for(var q=0;q<kw.length;q++){if(t.indexOf(kw[q])>=0||t==='AI'){hit=true;break;}}}}if(hit)addHideClass(e);}}function run(){for(var j=0;j<roots.length;j++){try{scan(roots[j]);}catch(e){}}}run();var ds=[200,600,1200,2000,3200,5000];for(var d=0;d<ds.length;d++){(function(ms){setTimeout(run,ms);})(ds[d]);}try{var mo=new MutationObserver(function(){if(!window.__vrcPending){window.__vrcPending=1;setTimeout(function(){window.__vrcPending=0;run();},120);}});mo.observe(document.documentElement||document.body,{childList:true,subtree:true});}catch(e){}})();]=]

  local runInjectCss = function(view)
    -- 仅用 evaluateJavascript：不会触发导航，避免打断页面加载导致 ERR_CACHE_MISS
    pcall(function() view.evaluateJavascript(INJECT_JS, nil) end)
  end

  local detailClient = {
    shouldOverrideUrlLoading = function(view, target)
      target = tostring(target or "")
      local lower = string.lower(target)
      if string.sub(lower, 1, 11) == "javascript:" then return false end
      if string.sub(lower, 1, 7) == "http://" or string.sub(lower, 1, 8) == "https://" then
        pcall(function() view.loadUrl(target) end)
        return true
      end
      Toast.makeText(activity, "仅支持 HTTP/HTTPS 网页链接", Toast.LENGTH_SHORT).show()
      return true
    end,
    onPageStarted = function(view, target, favicon)
      pcall(function() progress.setVisibility(View.VISIBLE) end)
      pcall(function() progress.setProgress(0) end)
    end,
    onPageFinished = function(view, target)
      pcall(function() progress.setVisibility(View.GONE) end)
      runInjectCss(view)
      pcall(function()
        view.postDelayed(Runnable{
          run = function() runInjectCss(view) end,
        }, 1200)
      end)
    end,
    onReceivedHttpAuthRequest = function(view, handler, host, realm)
      local cfg = readProxyConfig()
      if cfg and cfg.enabled and cfg.host ~= "" and string.find(tostring(host), cfg.host, 1, true) then
        handler.proceed(cfg.username, cfg.password)
      else
        handler.cancel()
      end
    end,
    onReceivedError = function(view, request, error)
      local mainFrame = false
      pcall(function() mainFrame = request.isForMainFrame() end)
      if mainFrame then
        pcall(function() progress.setVisibility(View.GONE) end)
        Toast.makeText(activity, "页面加载失败，请检查网络或代理设置", Toast.LENGTH_SHORT).show()
      end
    end,
  }
  if not pcall(function() web.setWebViewClient(detailClient) end) then
    pcall(function() web.setWebViewClient(WebViewClient()) end)
  end

  local detailChrome = {
    onProgressChanged = function(view, newProgress)
      if newProgress >= 100 then
        pcall(function() progress.setVisibility(View.GONE) end)
      else
        pcall(function()
          progress.setVisibility(View.VISIBLE)
          progress.setProgress(newProgress)
        end)
      end
    end,
  }
  if not pcall(function() web.setWebChromeClient(detailChrome) end) then
    pcall(function() web.setWebChromeClient(WebChromeClient()) end)
  end

  applyWebViewProxy(readProxyConfig(), function()
    if currentWeb == web then pcall(function() web.loadUrl(item.url) end) end
  end)

  -- 带联系方式的入口（代注册 QQ联系）：底部保留一行，右侧提供跳转浏览器/复制链接
  if item.contactUrl then
    local contactCard = makeCard(20)
    local cclp = LinearLayout.LayoutParams(-1, -2)
    cclp.topMargin = dp(16)
    content.addView(contactCard, cclp)

    local ctRow = LinearLayout(activity)
    ctRow.setOrientation(0)
    ctRow.setGravity(Gravity.CENTER_VERTICAL)
    ctRow.setPadding(dp(14), dp(12), dp(10), dp(12))
    ctRow.setClickable(true)
    contactCard.addView(ctRow, FrameLayout.LayoutParams(-1, -2))

    local ctIcon = LinearLayout(activity)
    ctIcon.setGravity(Gravity.CENTER)
    ctIcon.setBackground(drawable("#" .. C.chipAlpha .. string.gsub(C.primary, "#", ""), 14))
    ctRow.addView(ctIcon, LinearLayout.LayoutParams(dp(42), dp(42)))
    addIcon(ctIcon, "chat", 20, accentTint(C.primary))

    local ctMid = LinearLayout(activity)
    ctMid.setOrientation(1)
    local ctmlp = LinearLayout.LayoutParams(0, -2, 1)
    ctmlp.leftMargin = dp(13)
    ctRow.addView(ctMid, ctmlp)

    local ctTitle = TextView(activity)
    ctTitle.setText("QQ联系")
    ctTitle.setTextSize(15)
    ctTitle.setTextColor(Color.parseColor(C.onSurface))
    ctTitle.getPaint().setFakeBoldText(true)
    ctMid.addView(ctTitle)

    local ctSub = TextView(activity)
    ctSub.setText("加QQ好友 · 咨询代注册")
    ctSub.setTextSize(12)
    ctSub.setTextColor(Color.parseColor(C.onSurfaceVar))
    local ctslp = LinearLayout.LayoutParams(-2, -2)
    ctslp.topMargin = dp(3)
    ctMid.addView(ctSub, ctslp)

    -- 右侧图标：跳转浏览器、复制链接
    local function contactIconBtn(iconName, desc, onClick)
      local b = LinearLayout(activity)
      b.setGravity(Gravity.CENTER)
      b.setClickable(true)
      b.setContentDescription(desc)
      local rip = RippleDrawable(
        ColorStateList.valueOf(Color.parseColor(C.rippleTint)),
        drawable("#00000000", 100),
        drawable("#FFFFFFFF", 100))
      b.setBackground(rip)
      addIcon(b, iconName, 21, C.onSurface)
      b.onClick = onClick
      ctRow.addView(b, LinearLayout.LayoutParams(dp(42), dp(42)))
      return b
    end
    contactIconBtn("open_in_new", "跳转到浏览器", function()
      openExternalBrowser(item.contactUrl)
    end)
    contactIconBtn("content_copy", "复制链接", function()
      copyText(item.contactUrl)
    end)

    ctRow.onClick = function()
      if openUrl then openUrl(item.contactUrl) end
    end
  else
    -- 同组其他入口（单击进入对应详情页并在页内访问链接）
    local others = nil
    for _, it in ipairs(group.items) do
      if it ~= item then
        others = others or {}
        others[#others + 1] = it
      end
    end

    if others then
      addSectionHeader(content, "同组入口", "#" .. group.color)
      local relCard = makeCard(20)
      content.addView(relCard, LinearLayout.LayoutParams(-1, -2))

      local relInner = LinearLayout(activity)
      relInner.setOrientation(1)
      relCard.addView(relInner, FrameLayout.LayoutParams(-1, -2))

      local prev = nil
      for _, it in ipairs(others) do
        if prev then
          local div = View(activity)
          div.setBackgroundColor(Color.parseColor(C.divider))
          local dlp = LinearLayout.LayoutParams(-1, dp(1))
          dlp.leftMargin = dp(72)
          relInner.addView(div, dlp)
        end
        local row = buildRow(it, group, true)
        relInner.addView(row, LinearLayout.LayoutParams(-1, -2))
        prev = it
      end
    end
  end

  if opts and opts.extra then opts.extra(content) end

  return page
end

-- ===== 本地页面栈与浮层控制 =====
local navStack = {}
local overlayShown = false
local updateDialogShown = false
local noticeDialogShown = false
local pendingAutoCheck = false
local proxyDialogShown = false
local browserShown = false
local lastBackAt = -1000

local function destroyActiveWebView()
  if activeWebView then
    pcall(function() activeWebView.stopLoading() end)
    pcall(function() activeWebView.destroy() end)
    activeWebView = nil
  end
end

local function closeLocal()
  destroyActiveWebView()
  navStack = {}
  overlayShown = false
  overlayHost.removeAllViews()
  overlayHost.setVisibility(View.GONE)
end

local function renderLocalPage(def)
  destroyActiveWebView()
  overlayHost.removeAllViews()
  local page = buildDetailPage(def.item, def.group, def.opts)
  overlayHost.addView(page, FrameLayout.LayoutParams(-1, -1))
  overlayHost.setVisibility(View.VISIBLE)
  overlayShown = true

  page.setAlpha(0)
  page.setTranslationX(dp(26))
  page.animate().alpha(1).translationX(0).setDuration(240)
    .setInterpolator(DecelerateInterpolator()).start()

  pcall(function() overlayHost.requestFocus() end)
end

openDetail = function(item, group, opts)
  navStack[#navStack + 1] = { item = item, group = group, opts = opts }
  renderLocalPage(navStack[#navStack])
  pcall(function()
    local imm = activity.getSystemService(Context.INPUT_METHOD_SERVICE)
    imm.hideSoftInputFromWindow(activity.getWindow().getDecorView().getWindowToken(), 0)
  end)
end

goBackLocal = function()
  table.remove(navStack)
  local prev = navStack[#navStack]
  if prev then
    renderLocalPage(prev)
  else
    closeLocal()
  end
  return true
end

local function handleBack()
  local now = os.clock()
  -- 代理设置弹窗优先关闭
  if proxyDialogShown and closeProxyDialog then
    closeProxyDialog()
    lastBackAt = now
    return true
  end
  -- 公告弹窗优先关闭
  if noticeDialogShown and closeNoticeDialog then
    closeNoticeDialog()
    lastBackAt = now
    return true
  end
  -- 更新弹窗优先关闭
  if updateDialogShown and closeUpdateDialog then
    closeUpdateDialog()
    lastBackAt = now
    return true
  end
  -- 内置浏览器：优先回退网页历史，历史为空时关闭浏览器
  if browserShown then
    if activeWebView and activeWebView.canGoBack() then
      activeWebView.goBack()
    elseif closeLocalBrowser then
      closeLocalBrowser()
    end
    lastBackAt = now
    return true
  end
  if not overlayShown then return false end
  -- 详情页内嵌网页优先回退历史，历史为空时退回上一详情页
  if activeWebView and activeWebView.canGoBack() then
    activeWebView.goBack()
    lastBackAt = now
    return true
  end
  if now - lastBackAt < 0.25 then return true end
  lastBackAt = now
  goBackLocal()
  return true
end

pcall(function()
  overlayHost.setOnKeyListener({
    onKey = function(v, keyCode, event)
      if keyCode == 4 and event.getAction() == 0 then
        return handleBack()
      end
      return false
    end,
  })
end)

pcall(function()
  browserHost.setOnKeyListener({
    onKey = function(v, keyCode, event)
      if keyCode == 4 and event.getAction() == 0 then
        return handleBack()
      end
      return false
    end,
  })
end)

-- Fusion App 若回调 onKeyDown，则在浮层内接管返回键
function onKeyDown(keyCode, event)
  if keyCode == 4 and (overlayShown or noticeDialogShown or updateDialogShown or proxyDialogShown or browserShown) then
    return handleBack()
  end
  return false
end

-- ===== 更新检查 & 弹窗 =====
local updateChecking = false

local function getPrefs()
  local ok, p = pcall(function()
    return activity.getSharedPreferences("vrc_update", Context.MODE_PRIVATE)
  end)
  if ok and p then return p end
  return nil
end

local function prefNum(key, def, isLong)
  local p = getPrefs()
  if not p then return def end
  local ok, v = pcall(function()
    if isLong then return p.getLong(key, def) end
    return p.getInt(key, def)
  end)
  if ok and v ~= nil then
    local n = tonumber(v)
    if n then return n end
  end
  return def
end

local function prefSet(key, value, isLong)
  local p = getPrefs()
  if not p then return end
  pcall(function()
    local e = p.edit()
    if isLong then
      e.putLong(key, value)
    else
      e.putInt(key, value)
    end
    e.apply()
  end)
end

-- ===== 自定义 HTTP 代理 =====
local PROXY_PREF = "vrc_proxy"

local function getProxyPrefs()
  local ok, p = pcall(function()
    return activity.getSharedPreferences(PROXY_PREF, Context.MODE_PRIVATE)
  end)
  if ok and p then return p end
  return nil
end

local function proxyPrefString(p, key, def)
  local ok, v = pcall(function() return p.getString(key, def) end)
  if ok and v ~= nil then return tostring(v) end
  return def
end

readProxyConfig = function()
  local cfg = { enabled = false, host = "", port = "8080", username = "", password = "" }
  local p = getProxyPrefs()
  if not p then return cfg end
  pcall(function() cfg.enabled = p.getBoolean("enabled", false) end)
  cfg.host = proxyPrefString(p, "host", "")
  cfg.port = proxyPrefString(p, "port", "8080")
  cfg.username = proxyPrefString(p, "username", "")
  cfg.password = proxyPrefString(p, "password", "")
  return cfg
end

local function saveProxyConfig(cfg)
  local p = getProxyPrefs()
  if not p then return false end
  local ok = pcall(function()
    local e = p.edit()
    e.putBoolean("enabled", cfg.enabled)
    e.putString("host", cfg.host)
    e.putString("port", cfg.port)
    e.putString("username", cfg.username)
    e.putString("password", cfg.password)
    e.apply()
  end)
  return ok
end

local function trimText(s)
  s = tostring(s or "")
  return (string.gsub(string.gsub(s, "^%s+", ""), "%s+$", ""))
end

local function validateProxyConfig(cfg)
  cfg.host = trimText(cfg.host)
  cfg.port = trimText(cfg.port)
  cfg.username = trimText(cfg.username)
  if cfg.host == "" then
    if cfg.enabled then return false, "请输入代理服务器地址" end
    return true, ""
  end
  if string.find(cfg.host, "://", 1, true) or string.find(cfg.host, "/", 1, true) then
    return false, "代理地址只需填写主机名或 IP"
  end
  local port = tonumber(cfg.port)
  if not port or port < 1 or port > 65535 or port ~= math.floor(port) then
    return false, "端口需为 1–65535 之间的整数"
  end
  cfg.port = tostring(port)
  return true, ""
end

-- 通过 Authenticator 提供代理认证，兼容 HTTP/HTTPS 目标的 CONNECT 认证
local function withProxyAuth(cfg, fn)
  if cfg.username == "" and cfg.password == "" then return fn() end
  local old = nil
  pcall(function() old = Authenticator.getDefault() end)
  local auth = Authenticator{
    getPasswordAuthentication = function()
      return PasswordAuthentication(cfg.username, String(cfg.password).toCharArray(), cfg.host, tonumber(cfg.port) or 8080, "Basic")
    end,
  }
  pcall(function() Authenticator.setDefault(auth) end)
  local ok, result = pcall(fn)
  pcall(function() Authenticator.setDefault(old) end)
  if not ok then error(result) end
  return result
end

local function openNetworkConnection(url, cfg, timeout)
  local proxy = nil
  if cfg.enabled and cfg.host ~= "" then
    proxy = Proxy(Proxy.Type.HTTP, InetSocketAddress(cfg.host, tonumber(cfg.port) or 8080))
  end

  local function connect()
    local u = URL(url)
    local conn
    if proxy then
      conn = u.openConnection(proxy)
    else
      conn = u.openConnection()
    end
    conn.setConnectTimeout(timeout or 6000)
    conn.setReadTimeout(timeout or 6000)
    conn.setInstanceFollowRedirects(true)
    conn.setRequestProperty("User-Agent", "VRCKuaijie/" .. APP_VERSION_NAME)
    if proxy and (cfg.username ~= "" or cfg.password ~= "") then
      local raw = cfg.username .. ":" .. cfg.password
      local encoded = Base64.encodeToString(String(raw).getBytes("UTF-8"), Base64.NO_WRAP)
      conn.setRequestProperty("Proxy-Authorization", "Basic " .. encoded)
    end
    return conn
  end

  if proxy then return withProxyAuth(cfg, connect) end
  return connect()
end

-- 测试当前代理是否能连接 VRChat；结果回调切回 UI 线程
testProxyConnection = function(cfg, callback)
  local function post(ok, msg)
    pcall(function()
      activity.runOnUiThread(Runnable{
        run = function() callback(ok, msg) end,
      })
    end)
  end

  local started = pcall(function()
    Thread(Runnable{
      run = function()
        local conn = nil
        local ok, code = pcall(function()
          conn = openNetworkConnection("https://vrchat.com/", cfg, 6000)
          return conn.getResponseCode()
        end)
        if conn then pcall(function() conn.disconnect() end) end
        if not ok then
          post(false, "连接失败：" .. tostring(code))
        elseif tonumber(code) == 407 then
          post(false, "代理要求认证，请检查账号密码")
        elseif tonumber(code) and tonumber(code) >= 200 and tonumber(code) < 500 then
          post(true, "代理连接正常（HTTP " .. tostring(code) .. "）")
        else
          post(false, "目标返回 HTTP " .. tostring(code))
        end
      end,
    }).start()
  end)
  if not started then post(false, "无法启动连接测试") end
end

-- ===== 应用内置浏览器 =====
applyWebViewProxy = function(cfg, done)
  local called = false
  local function finish()
    if called then return end
    called = true
    pcall(function()
      activity.runOnUiThread(Runnable{
        run = function() done() end,
      })
    end)
  end

  local started = false
  pcall(function()
    -- AndroidX WebKit 在部分 Fusion App 运行时中可用；不可用时静默回退系统网络
    import "androidx.webkit.*"
    if not WebViewFeature.isFeatureSupported(WebViewFeature.PROXY_OVERRIDE) then
      finish()
      return
    end
    local controller = ProxyController.getInstance()
    local executor = Executor{
      execute = function(command) command.run() end,
    }
    local listener = Runnable{ run = function() finish() end }
    if cfg.enabled and cfg.host ~= "" then
      local builder = ProxyConfig.Builder()
      builder.addProxyRule("http://" .. cfg.host .. ":" .. cfg.port)
      controller.setProxyOverride(builder.build(), executor, listener)
      started = true
    else
      controller.clearProxyOverride(executor, listener)
      started = true
    end
  end)
  if not started then finish() end
end

closeLocalBrowser = function()
  browserShown = false
  if activeWebView then
    pcall(function() activeWebView.stopLoading() end)
    pcall(function() activeWebView.destroy() end)
    activeWebView = nil
  end
  browserHost.removeAllViews()
  browserHost.setVisibility(View.GONE)
end

openLocalBrowser = function(url)
  url = tostring(url or "")
  if url == "" then
    Toast.makeText(activity, "链接地址为空", Toast.LENGTH_SHORT).show()
    return
  end
  local lower = string.lower(url)
  if string.sub(lower, 1, 7) ~= "http://" and string.sub(lower, 1, 8) ~= "https://" then
    Toast.makeText(activity, "仅支持 HTTP/HTTPS 网页链接", Toast.LENGTH_SHORT).show()
    return
  end

  if closeLocalBrowser then closeLocalBrowser() end
  if proxyDialogShown and closeProxyDialog then closeProxyDialog() end
  if updateDialogShown and closeUpdateDialog then closeUpdateDialog() end
  pcall(function()
    local imm = activity.getSystemService(Context.INPUT_METHOD_SERVICE)
    imm.hideSoftInputFromWindow(activity.getWindow().getDecorView().getWindowToken(), 0)
  end)

  local ok = pcall(function()
    local root = LinearLayout(activity)
    root.setOrientation(1)
    root.setBackgroundColor(Color.parseColor(C.surface))
    root.setClickable(true)
    root.onClick = function() end

    local toolbar = LinearLayout(activity)
    toolbar.setOrientation(0)
    toolbar.setGravity(Gravity.CENTER_VERTICAL)
    toolbar.setBackgroundColor(Color.parseColor(C.surfaceContainer))
    toolbar.setPadding(dp(6), dp(6), dp(6), dp(6))
    root.addView(toolbar, LinearLayout.LayoutParams(-1, dp(56)))

    local function toolButton(iconName)
      local btn = LinearLayout(activity)
      btn.setGravity(Gravity.CENTER)
      btn.setClickable(true)
      btn.setBackground(RippleDrawable(
        ColorStateList.valueOf(Color.parseColor(C.rippleTint)),
        drawable("#00000000", 100),
        drawable("#FFFFFFFF", 100)))
      local desc = {
        arrow_back = "返回",
        open_in_new = "跳转至浏览器",
        content_copy = "复制链接",
        close = "关闭",
      }
      btn.setContentDescription(desc[iconName] or "")
      addIcon(btn, iconName, 21, C.onSurface)
      return btn
    end

    local backBtn = toolButton("arrow_back")
    toolbar.addView(backBtn, LinearLayout.LayoutParams(dp(42), dp(42)))

    local titleTv = TextView(activity)
    titleTv.setText("加载中…")
    titleTv.setTextSize(15)
    titleTv.setTextColor(Color.parseColor(C.onSurface))
    titleTv.getPaint().setFakeBoldText(true)
    titleTv.setSingleLine(true)
    titleTv.setEllipsize(TextUtils.TruncateAt.END)
    local tlp = LinearLayout.LayoutParams(0, -2, 1)
    tlp.leftMargin = dp(8)
    tlp.rightMargin = dp(8)
    toolbar.addView(titleTv, tlp)

    local externalBtn = toolButton("open_in_new")
    toolbar.addView(externalBtn, LinearLayout.LayoutParams(dp(42), dp(42)))

    local copyBtn = toolButton("content_copy")
    toolbar.addView(copyBtn, LinearLayout.LayoutParams(dp(42), dp(42)))

    local closeBtn = toolButton("close")
    toolbar.addView(closeBtn, LinearLayout.LayoutParams(dp(42), dp(42)))

    local progress = ProgressBar(activity, nil, R.attr.progressBarStyleHorizontal)
    progress.setMax(100)
    progress.setProgress(0)
    progress.setVisibility(View.GONE)
    pcall(function()
      progress.setProgressTintList(ColorStateList.valueOf(Color.parseColor(C.primary)))
    end)
    root.addView(progress, LinearLayout.LayoutParams(-1, dp(3)))

    local web = WebView(activity)
    web.setBackgroundColor(Color.parseColor(C.surface))
    root.addView(web, LinearLayout.LayoutParams(-1, 0, 1))
    activeWebView = web

    local settings = web.getSettings()
    settings.setJavaScriptEnabled(true)
    settings.setDomStorageEnabled(true)
    settings.setDatabaseEnabled(true)
    settings.setSupportZoom(true)
    settings.setBuiltInZoomControls(true)
    settings.setDisplayZoomControls(false)
    settings.setUseWideViewPort(true)
    settings.setLoadWithOverviewMode(true)
    pcall(function() settings.setMixedContentMode(WebSettings.MIXED_CONTENT_NEVER_ALLOW) end)
    settings.setUserAgentString(settings.getUserAgentString() .. " VRCKuaijie/" .. APP_VERSION_NAME)

    pcall(function()
      local cookies = CookieManager.getInstance()
      cookies.setAcceptCookie(true)
      cookies.setAcceptThirdPartyCookies(web, true)
    end)

    local function keepInside(view, target)
      target = tostring(target or "")
      local targetLower = string.lower(target)
      if string.sub(targetLower, 1, 7) == "http://" or string.sub(targetLower, 1, 8) == "https://" then
        view.loadUrl(target)
        return true
      end
      Toast.makeText(activity, "仅支持 HTTP/HTTPS 网页链接", Toast.LENGTH_SHORT).show()
      return true
    end

    local browserClient = {
      shouldOverrideUrlLoading = function(view, target)
        return keepInside(view, target)
      end,
      onPageStarted = function(view, target, favicon)
        pcall(function() progress.setVisibility(View.VISIBLE) end)
        pcall(function() progress.setProgress(0) end)
        pcall(function() titleTv.setText(target or "加载中…") end)
      end,
      onPageFinished = function(view, target)
        pcall(function() progress.setVisibility(View.GONE) end)
        pcall(function()
          local pageTitle = web.getTitle()
          titleTv.setText((pageTitle and pageTitle ~= "") and pageTitle or (target or "内置浏览器"))
        end)
        pcall(function() backBtn.setAlpha(web.canGoBack() and 1 or 0.45) end)
      end,
      onReceivedHttpAuthRequest = function(view, handler, host, realm)
        local cfg = readProxyConfig()
        if cfg and cfg.enabled and cfg.host ~= "" and string.find(tostring(host), cfg.host, 1, true) then
          handler.proceed(cfg.username, cfg.password)
        else
          handler.cancel()
        end
      end,
      onReceivedError = function(view, request, error)
        local mainFrame = false
        pcall(function() mainFrame = request.isForMainFrame() end)
        if mainFrame then
          pcall(function() progress.setVisibility(View.GONE) end)
          pcall(function() titleTv.setText("加载失败") end)
          Toast.makeText(activity, "页面加载失败，请检查网络或代理设置", Toast.LENGTH_SHORT).show()
        end
      end,
    }
    if not pcall(function() web.setWebViewClient(browserClient) end) then
      pcall(function() web.setWebViewClient(WebViewClient()) end)
    end

    local browserChrome = {
      onProgressChanged = function(view, newProgress)
        if newProgress >= 100 then
          pcall(function() progress.setVisibility(View.GONE) end)
        else
          pcall(function()
            progress.setVisibility(View.VISIBLE)
            progress.setProgress(newProgress)
          end)
        end
      end,
    }
    if not pcall(function() web.setWebChromeClient(browserChrome) end) then
      pcall(function() web.setWebChromeClient(WebChromeClient()) end)
    end

    backBtn.onClick = function()
      if web.canGoBack() then web.goBack() else closeLocalBrowser() end
    end
    externalBtn.onClick = function()
      local current = web.getUrl()
      if current and current ~= "" then openExternalBrowser(current) end
    end
    copyBtn.onClick = function()
      local current = web.getUrl()
      if current and current ~= "" then copyText(current) end
    end
    closeBtn.onClick = function() closeLocalBrowser() end
    pcall(function() backBtn.setAlpha(0.45) end)

    browserHost.removeAllViews()
    browserHost.addView(root, FrameLayout.LayoutParams(-1, -1))
    browserShown = true
    browserHost.setAlpha(0)
    browserHost.setVisibility(View.VISIBLE)
    browserHost.animate().alpha(1).setDuration(180).start()
    pcall(function() browserHost.requestFocus() end)

    local cfg = readProxyConfig()
    applyWebViewProxy(cfg, function()
      if activeWebView == web and browserShown then
        pcall(function() web.loadUrl(url) end)
      end
    end)
  end)

  if not ok then
    closeLocalBrowser()
    Toast.makeText(activity, "当前系统 WebView 不可用", Toast.LENGTH_SHORT).show()
  end
end

local function parseManifest(body)
  if type(body) ~= "string" or body == "" then return nil end
  body = string.gsub(body, "^\239\187\191", "")   -- 去掉 UTF-8 BOM
  local ok, obj = pcall(function() return JSONObject(body) end)
  if not ok or obj == nil then return nil end

  local okc, code = pcall(function() return obj.getInt("versionCode") end)
  if not okc or code == nil then return nil end

  local name, log, url = "", "", ""
  pcall(function() name = obj.optString("versionName", "") end)
  pcall(function() log = obj.optString("changelog", "") end)
  pcall(function() url = obj.optString("url", "") end)

  return {
    versionCode = tonumber(code),
    versionName = tostring(name or ""),
    changelog = tostring(log or ""),
    url = tostring(url or ""),
  }
end

local function readLocalManifest()
  local ok, manifest = pcall(function()
    local f = io.open(UPDATE_LOCAL_FILE, "r")
    if not f then return nil end
    local body = f:read("*a")
    f:close()
    return parseManifest(body)
  end)
  if ok then return manifest end
  return nil
end

-- 后台线程拉取清单，回调切回 UI 线程
local function fetchManifest(url, callback)
  -- jsDelivr 会缓存 GitHub 文件，附加时间戳绕过缓存，确保公告/更新改动及时生效
  if string.find(url, "cdn.jsdelivr.net", 1, true) then
    url = url .. (string.find(url, "?", 1, true) and "&_t=" or "?_t=") .. tostring(os.time())
  end
  local function post(body)
    pcall(function()
      activity.runOnUiThread(Runnable{
        run = function() callback(body) end,
      })
    end)
  end

  local ok = pcall(function()
    Thread(Runnable{
      run = function()
        local body = nil
        local conn = nil
        pcall(function()
          local proxyCfg = readProxyConfig()
          conn = openNetworkConnection(url, proxyCfg, 6000)
          if conn.getResponseCode() == 200 then
            local reader = BufferedReader(InputStreamReader(conn.getInputStream(), "UTF-8"))
            local sb = StringBuilder()
            local line = reader.readLine()
            while line ~= nil do
              sb.append(line)
              sb.append("\n")
              line = reader.readLine()
            end
            reader.close()
            body = sb.toString()
          end
        end)
        if conn then pcall(function() conn.disconnect() end) end
        post(body)
      end,
    }).start()
  end)

  if not ok then post(nil) end
end

local function buildUpdateDialog(m)
  local card = makeCard(28)
  card.setClickable(true)
  card.onClick = function() end

  local content = LinearLayout(activity)
  content.setOrientation(1)
  content.setPadding(dp(22), dp(22), dp(22), dp(18))
  card.addView(content, FrameLayout.LayoutParams(-1, -2))

  -- 标题区
  local head = LinearLayout(activity)
  head.setOrientation(0)
  head.setGravity(Gravity.CENTER_VERTICAL)
  content.addView(head, LinearLayout.LayoutParams(-1, -2))

  local iconWrap = LinearLayout(activity)
  iconWrap.setGravity(Gravity.CENTER)
  iconWrap.setBackground(drawable(C.badgeBg, 100))
  head.addView(iconWrap, LinearLayout.LayoutParams(dp(46), dp(46)))

  addIcon(iconWrap, "system_update", 22, C.primary)

  local col = LinearLayout(activity)
  col.setOrientation(1)
  local clp = LinearLayout.LayoutParams(0, -2, 1)
  clp.leftMargin = dp(14)
  head.addView(col, clp)

  local label = TextView(activity)
  label.setText("发现新版本")
  label.setTextSize(12)
  label.setTextColor(Color.parseColor(C.primary))
  label.getPaint().setFakeBoldText(true)
  col.addView(label)

  local ver = TextView(activity)
  ver.setText("VRC快捷 " .. (m.versionName ~= "" and m.versionName or "新版本"))
  ver.setTextSize(20)
  ver.setTextColor(Color.parseColor(C.onSurface))
  ver.getPaint().setFakeBoldText(true)
  ver.setSingleLine(true)
  ver.setEllipsize(TextUtils.TruncateAt.END)
  local vlp = LinearLayout.LayoutParams(-2, -2)
  vlp.topMargin = dp(2)
  col.addView(ver, vlp)

  local sub = TextView(activity)
  sub.setText("当前版本 v" .. APP_VERSION_NAME)
  sub.setTextSize(11)
  sub.setTextColor(Color.parseColor(C.onSurfaceVar))
  local slp = LinearLayout.LayoutParams(-2, -2)
  slp.topMargin = dp(2)
  col.addView(sub, slp)

  -- 更新内容
  local cap = TextView(activity)
  cap.setText("更新内容")
  cap.setTextSize(12)
  cap.setTextColor(Color.parseColor(C.onSurface))
  cap.getPaint().setFakeBoldText(true)
  local caplp = LinearLayout.LayoutParams(-1, -2)
  caplp.topMargin = dp(20)
  caplp.bottomMargin = dp(8)
  content.addView(cap, caplp)

  local log = TextView(activity)
  log.setText((m.changelog ~= "" and m.changelog) or "修复已知问题，优化使用体验。")
  log.setTextSize(13)
  log.setTextColor(Color.parseColor(C.onSurfaceVar))
  log.setLineSpacing(dp(4), 1)
  log.setMaxLines(10)
  log.setEllipsize(TextUtils.TruncateAt.END)
  content.addView(log, LinearLayout.LayoutParams(-1, -2))

  -- 操作按钮
  local primary = detailButton("前往更新", true, function()
    closeUpdateDialog()
    if m.url and m.url ~= "" then
      openUrl(m.url)
    else
      Toast.makeText(activity, "暂无下载地址", Toast.LENGTH_SHORT).show()
    end
  end)
  local plp = LinearLayout.LayoutParams(-1, dp(50))
  plp.topMargin = dp(22)
  content.addView(primary, plp)

  local later = TextView(activity)
  later.setText("稍后再说")
  later.setTextSize(14)
  later.setTextColor(Color.parseColor(C.onSurfaceVar))
  later.getPaint().setFakeBoldText(true)
  later.setGravity(Gravity.CENTER)
  later.setClickable(true)
  later.setBackground(RippleDrawable(
    ColorStateList.valueOf(Color.parseColor(C.rippleTint)),
    drawable("#00000000", 18),
    drawable("#FFFFFFFF", 18)))
  local llp = LinearLayout.LayoutParams(-1, dp(46))
  llp.topMargin = dp(4)
  content.addView(later, llp)
  later.onClick = function() closeUpdateDialog() end

  local skip = TextView(activity)
  skip.setText("本版本不再提示")
  skip.setTextSize(11)
  skip.setTextColor(Color.parseColor(C.hint))
  skip.setGravity(Gravity.CENTER)
  skip.setClickable(true)
  skip.setPadding(0, dp(8), 0, dp(2))
  content.addView(skip, LinearLayout.LayoutParams(-1, -2))
  skip.onClick = function()
    prefSet("skipVersion", m.versionCode or 0, false)
    closeUpdateDialog()
    Toast.makeText(activity, "已忽略该版本", Toast.LENGTH_SHORT).show()
  end

  return card
end

local function showUpdateDialog(m)
  updateDialogShown = true
  dialogHost.removeAllViews()

  local card = buildUpdateDialog(m)
  local lp = FrameLayout.LayoutParams(-1, -2)
  lp.leftMargin = dp(26)
  lp.rightMargin = dp(26)
  lp.gravity = Gravity.CENTER
  dialogHost.addView(card, lp)

  dialogHost.setAlpha(0)
  dialogHost.setVisibility(View.VISIBLE)
  dialogHost.animate().alpha(1).setDuration(180).start()

  card.setScaleX(0.92)
  card.setScaleY(0.92)
  card.setAlpha(0)
  card.animate().scaleX(1).scaleY(1).alpha(1).setDuration(220)
    .setInterpolator(DecelerateInterpolator()).start()

  pcall(function() dialogHost.requestFocus() end)
  pcall(function()
    local imm = activity.getSystemService(Context.INPUT_METHOD_SERVICE)
    imm.hideSoftInputFromWindow(activity.getWindow().getDecorView().getWindowToken(), 0)
  end)
end

closeUpdateDialog = function()
  updateDialogShown = false
  dialogHost.removeAllViews()
  dialogHost.setVisibility(View.GONE)
end

-- ===== 公告弹窗 =====
local function parseNoticeBody(body)
  if type(body) ~= "string" or body == "" then return nil end
  local ok, res = pcall(function()
    body = string.gsub(body, "^\239\187\191", "")
    local j = JSONObject(body)
    local v = j.optInt("version", NOTICE_VERSION)
    local t = j.optString("title", NOTICE_TITLE)
    local arr = j.optJSONArray("lines")
    local lines = {}
    if arr then
      for i = 0, arr.length() - 1 do
        local line = arr.optString(i, "")
        if line and line ~= "" then lines[#lines + 1] = tostring(line) end
        if #lines >= 8 then break end
      end
    end
    if #lines == 0 then return nil end
    return { version = tonumber(v) or NOTICE_VERSION, title = tostring(t or NOTICE_TITLE), lines = lines }
  end)
  if ok then return res end
  return nil
end

local function readNoticeConfig()
  local cfg = { version = NOTICE_VERSION, title = NOTICE_TITLE, lines = NOTICE_LINES }
  local ok, res = pcall(function()
    local f = io.open(NOTICE_LOCAL_FILE, "r")
    if not f then return nil end
    local body = f:read("*a")
    f:close()
    return parseNoticeBody(body)
  end)
  if ok and res then return res end
  return cfg
end

-- 从本地配置文件覆盖远程地址（改 GitHub 地址无需重新打包）
local function applyRemoteUrlOverride()
  local ok, cfg = pcall(function()
    local f = io.open(REMOTE_CONFIG_FILE, "r")
    if not f then return nil end
    local body = f:read("*a")
    f:close()
    if type(body) ~= "string" or body == "" then return nil end
    body = string.gsub(body, "^\239\187\191", "")
    local j = JSONObject(body)
    return {
      noticeUrl = tostring(j.optString("noticeUrl", "")),
      updateUrl = tostring(j.optString("updateUrl", "")),
    }
  end)
  if ok and cfg then
    if cfg.noticeUrl ~= "" then NOTICE_URL = cfg.noticeUrl end
    if cfg.updateUrl ~= "" then UPDATE_URL = cfg.updateUrl end
  end
end

local function scheduleAutoUpdateCheck()
  if not pendingAutoCheck then return end
  pendingAutoCheck = false
  pcall(function()
    dialogHost.postDelayed(Runnable{
      run = function()
        if checkForUpdate then checkForUpdate(false) end
      end,
    }, 400)
  end)
end

local function buildNoticeDialog(n, manual)
  local card = makeCard(28)
  card.setClickable(true)
  card.onClick = function() end

  local content = LinearLayout(activity)
  content.setOrientation(1)
  content.setPadding(dp(22), dp(22), dp(22), dp(18))
  card.addView(content, FrameLayout.LayoutParams(-1, -2))

  local head = LinearLayout(activity)
  head.setOrientation(0)
  head.setGravity(Gravity.CENTER_VERTICAL)
  content.addView(head, LinearLayout.LayoutParams(-1, -2))

  local iconWrap = LinearLayout(activity)
  iconWrap.setGravity(Gravity.CENTER)
  iconWrap.setBackground(drawable(C.badgeBg, 100))
  head.addView(iconWrap, LinearLayout.LayoutParams(dp(46), dp(46)))
  addIcon(iconWrap, "campaign", 22, C.primary)

  local col = LinearLayout(activity)
  col.setOrientation(1)
  local clp = LinearLayout.LayoutParams(0, -2, 1)
  clp.leftMargin = dp(14)
  head.addView(col, clp)

  local label = TextView(activity)
  label.setText("公告提醒")
  label.setTextSize(12)
  label.setTextColor(Color.parseColor(C.primary))
  label.getPaint().setFakeBoldText(true)
  col.addView(label)

  local title = TextView(activity)
  title.setText(n.title or NOTICE_TITLE)
  title.setTextSize(19)
  title.setTextColor(Color.parseColor(C.onSurface))
  title.getPaint().setFakeBoldText(true)
  title.setSingleLine(true)
  title.setEllipsize(TextUtils.TruncateAt.END)
  local tlp = LinearLayout.LayoutParams(-2, -2)
  tlp.topMargin = dp(2)
  col.addView(title, tlp)

  local sub = TextView(activity)
  sub.setText("VRC快捷 v" .. APP_VERSION_NAME .. (manual and "" or " · 启动提醒"))
  sub.setTextSize(11)
  sub.setTextColor(Color.parseColor(C.onSurfaceVar))
  local slp = LinearLayout.LayoutParams(-2, -2)
  slp.topMargin = dp(2)
  col.addView(sub, slp)

  local cap = TextView(activity)
  cap.setText("公告内容")
  cap.setTextSize(12)
  cap.setTextColor(Color.parseColor(C.onSurface))
  cap.getPaint().setFakeBoldText(true)
  local caplp = LinearLayout.LayoutParams(-1, -2)
  caplp.topMargin = dp(20)
  caplp.bottomMargin = dp(8)
  content.addView(cap, caplp)

  local bodyScroll = ScrollView(activity)
  bodyScroll.setFillViewport(false)
  content.addView(bodyScroll, LinearLayout.LayoutParams(-1, -2))

  local body = LinearLayout(activity)
  body.setOrientation(1)
  bodyScroll.addView(body, LinearLayout.LayoutParams(-1, -2))

  local lines = n.lines or {}
  for i = 1, #lines do
    local row = LinearLayout(activity)
    row.setOrientation(0)
    row.setGravity(Gravity.TOP)
    local rlp = LinearLayout.LayoutParams(-1, -2)
    if i > 1 then rlp.topMargin = dp(10) end
    body.addView(row, rlp)

    local dot = TextView(activity)
    dot.setText("•")
    dot.setTextSize(14)
    dot.setTextColor(Color.parseColor(C.primary))
    dot.getPaint().setFakeBoldText(true)
    row.addView(dot, LinearLayout.LayoutParams(-2, -2))

    local txt = TextView(activity)
    txt.setText(tostring(lines[i]))
    txt.setTextSize(13)
    txt.setTextColor(Color.parseColor(C.onSurfaceVar))
    txt.setLineSpacing(dp(3), 1)
    local xlp = LinearLayout.LayoutParams(0, -2, 1)
    xlp.leftMargin = dp(8)
    row.addView(txt, xlp)
  end

  local okBtn = detailButton("我知道了", true, function()
    prefSet("noticeVersion", tonumber(n.version) or NOTICE_VERSION, false)
    closeNoticeDialog()
  end)
  local olp = LinearLayout.LayoutParams(-1, dp(50))
  olp.topMargin = dp(20)
  content.addView(okBtn, olp)

  local chk = TextView(activity)
  chk.setText("检查更新")
  chk.setTextSize(13)
  chk.setTextColor(Color.parseColor(C.onSurfaceVar))
  chk.getPaint().setFakeBoldText(true)
  chk.setGravity(Gravity.CENTER)
  chk.setClickable(true)
  chk.setPadding(0, dp(10), 0, dp(2))
  content.addView(chk, LinearLayout.LayoutParams(-1, -2))
  chk.onClick = function()
    pendingAutoCheck = false
    prefSet("noticeVersion", tonumber(n.version) or NOTICE_VERSION, false)
    closeNoticeDialog()
    if checkForUpdate then checkForUpdate(true) end
  end

  return card
end

showNoticeDialog = function(n, manual)
  noticeDialogShown = true
  dialogHost.removeAllViews()
  local card = buildNoticeDialog(n or readNoticeConfig(), manual)
  local lp = FrameLayout.LayoutParams(-1, -2)
  lp.leftMargin = dp(26)
  lp.rightMargin = dp(26)
  lp.gravity = Gravity.CENTER
  dialogHost.addView(card, lp)

  dialogHost.setAlpha(0)
  dialogHost.setVisibility(View.VISIBLE)
  dialogHost.animate().alpha(1).setDuration(180).start()

  card.setScaleX(0.92)
  card.setScaleY(0.92)
  card.setAlpha(0)
  card.animate().scaleX(1).scaleY(1).alpha(1).setDuration(220)
    .setInterpolator(DecelerateInterpolator()).start()

  pcall(function() dialogHost.requestFocus() end)
end

closeNoticeDialog = function()
  noticeDialogShown = false
  dialogHost.removeAllViews()
  dialogHost.setVisibility(View.GONE)
  scheduleAutoUpdateCheck()
end

maybeShowNoticeDialog = function(after)
  local function finalize(n)
    local ver = tonumber(n.version) or NOTICE_VERSION
    if prefNum("noticeVersion", 0, false) >= ver then
      if after then after(false) end
      return false
    end
    showNoticeDialog(n, false)
    if after then after(true) end
    return true
  end
  local function fallback()
    finalize(readNoticeConfig())
  end
  -- 配置了远程公告地址时，优先拉取 GitHub 公告；失败或版本更低则回退本地/内置
  if NOTICE_URL ~= "" then
    fetchManifest(NOTICE_URL, function(body)
      local remote = parseNoticeBody(body)
      local loc = readNoticeConfig()
      if remote and (tonumber(remote.version) or 0) >= (tonumber(loc.version) or 0) then
        finalize(remote)
      else
        fallback()
      end
    end)
  else
    fallback()
  end
end

dialogHost.onClick = function()
  if proxyDialogShown and closeProxyDialog then
    closeProxyDialog()
  elseif noticeDialogShown and closeNoticeDialog then
    closeNoticeDialog()
  elseif updateDialogShown and closeUpdateDialog then
    closeUpdateDialog()
  end
end

pcall(function()
  dialogHost.setOnKeyListener({
    onKey = function(v, keyCode, event)
      if keyCode == 4 and event.getAction() == 0 then
        if proxyDialogShown and closeProxyDialog then
          closeProxyDialog()
          lastBackAt = os.clock()
          return true
        elseif noticeDialogShown and closeNoticeDialog then
          closeNoticeDialog()
          lastBackAt = os.clock()
          return true
        elseif updateDialogShown and closeUpdateDialog then
          closeUpdateDialog()
          lastBackAt = os.clock()
          return true
        end
      end
      return false
    end,
  })
end)

local function applyManifest(m, manual)
  if not m or not m.versionCode then
    if manual then
      Toast.makeText(activity, "检查更新失败，请稍后重试", Toast.LENGTH_SHORT).show()
    end
    return
  end

  if m.versionCode > APP_VERSION_CODE then
    if not manual and prefNum("skipVersion", 0, false) == m.versionCode then return end
    showUpdateDialog(m)
  elseif manual then
    Toast.makeText(activity, "当前已是最新版本", Toast.LENGTH_SHORT).show()
  end
end

checkForUpdate = function(manual)
  -- 本地清单优先
  local localM = readLocalManifest()
  if localM then
    applyManifest(localM, manual)
    return
  end

  if UPDATE_URL == "" then
    if manual then
      Toast.makeText(activity, "当前已是最新版本", Toast.LENGTH_SHORT).show()
    end
    return
  end

  if not manual then
    local last = prefNum("lastCheck", 0, true)
    if os.time() - last < UPDATE_INTERVAL_HOURS * 3600 then return end
  end

  if updateChecking then
    if manual then
      Toast.makeText(activity, "正在检查更新…", Toast.LENGTH_SHORT).show()
    end
    return
  end

  if manual then
    Toast.makeText(activity, "正在检查更新…", Toast.LENGTH_SHORT).show()
  end
  prefSet("lastCheck", os.time(), true)
  updateChecking = true

  fetchManifest(UPDATE_URL, function(body)
    updateChecking = false
    applyManifest(parseManifest(body), manual)
  end)
end

-- ===== 首页：头部 + 搜索 + 分组 =====
addHomeHeader()

local searchBox = EditText(activity)
searchBox.setHint("搜索入口…")
searchBox.setTextSize(14)
searchBox.setTextColor(Color.parseColor(C.onSurface))
searchBox.setHintTextColor(Color.parseColor(C.hint))
searchBox.setBackground(drawable(C.surfaceContainer, 100, C.outlineVariant))
searchBox.setSingleLine(true)
local searchIcon = iconDrawable("search", 18, C.hint)
if searchIcon then
  searchBox.setCompoundDrawablesWithIntrinsicBounds(searchIcon, nil, nil, nil)
  searchBox.setCompoundDrawablePadding(dp(8))
  searchBox.setPadding(dp(14), 0, dp(14), 0)
else
  searchBox.setPadding(dp(18), 0, dp(18), 0)
end
searchBox.setImeOptions(3)   -- IME_ACTION_SEARCH
-- 部分 ROM 聚焦时会画系统白色高亮框，关闭它
pcall(function() searchBox.setDefaultFocusHighlightEnabled(false) end)
local slp = LinearLayout.LayoutParams(-1, dp(48))
slp.bottomMargin = dp(6)
page1Ll.addView(searchBox, slp)

-- 搜索无结果时的空状态
local emptyView = TextView(activity)
emptyView.setText("没有找到相关入口\n换个关键词试试")
emptyView.setTextSize(13)
emptyView.setTextColor(Color.parseColor(C.hint))
emptyView.setGravity(Gravity.CENTER)
emptyView.setLineSpacing(dp(5), 1)
emptyView.setPadding(0, dp(38), 0, dp(8))
emptyView.setVisibility(View.GONE)
page1Ll.addView(emptyView, LinearLayout.LayoutParams(-1, -2))

local tracked = {}
local quickInserted = false

-- ===== 灰色小字提醒：链接需要梯子 =====
local function addVpnHint(parent, top)
  local t = TextView(activity)
  t.setText("温馨提醒：需要梯子才可进入")
  t.setTextSize(11)
  t.setTextColor(Color.parseColor(C.hint))
  local lp = LinearLayout.LayoutParams(-1, -2)
  lp.topMargin = dp(top or 8)
  lp.leftMargin = dp(6)
  parent.addView(t, lp)
end

-- 首页 = 官方入口 + 更多入口（快捷跳 Tab）+ 推广；被隐藏的分组各自在 Tab 里
for _, g in ipairs(groups) do
  if not HOME_HIDE[g.name] then
    buildGroup(page1Ll, g, tracked)
    if g.name == "官方入口" then addVpnHint(page1Ll) end
    if not quickInserted then
      -- “更多入口”同样参与搜索，可搜到“下载”等关键词
      buildGroup(page1Ll, {
        name = "更多入口", color = "A9CBD6", items = {
          { icon = "download", title = "下载渠道",   desc = "安卓 / iOS 安装包",     color = "3E7D4F", jump = 2 },
          { icon = "chart", title = "日志与状态", desc = "版本更新 · 服务监控",   color = "065279", jump = 3 },
        },
      }, tracked)
      quickInserted = true
    end
  end
end

-- ===== 其余页面 =====
local function addPageFoot(parent)
  local t = TextView(activity)
  t.setText("点按链接进入详情页，网页在页内直接访问")
  t.setTextSize(11)
  t.setTextColor(Color.parseColor(C.faint))
  t.setGravity(Gravity.CENTER)
  local lp = LinearLayout.LayoutParams(-1, -2)
  lp.topMargin = dp(18)
  parent.addView(t, lp)
end

-- 设置页：暗黑模式开关（M3 风格自绘 Switch）
local function addAppearanceCard(parent)
  local card = makeCard(20)

  local body = LinearLayout(activity)
  body.setOrientation(1)
  body.setPadding(dp(16), dp(14), dp(16), dp(14))
  card.addView(body, FrameLayout.LayoutParams(-1, -2))

  -- 标题行
  local row = LinearLayout(activity)
  row.setOrientation(0)
  row.setGravity(Gravity.CENTER_VERTICAL)
  body.addView(row, LinearLayout.LayoutParams(-1, -2))

  local chip = LinearLayout(activity)
  chip.setGravity(Gravity.CENTER)
  chip.setBackground(drawable("#" .. C.chipAlpha .. string.gsub(C.primary, "#", ""), 14))
  row.addView(chip, LinearLayout.LayoutParams(dp(42), dp(42)))
  addIcon(chip, "dark_mode", 20, accentTint(C.primary))

  local mid = LinearLayout(activity)
  mid.setOrientation(1)
  local mlp = LinearLayout.LayoutParams(0, -2, 1)
  mlp.leftMargin = dp(13)
  row.addView(mid, mlp)

  local title = TextView(activity)
  title.setText("主题模式")
  title.setTextSize(15)
  title.setTextColor(Color.parseColor(C.onSurface))
  title.getPaint().setFakeBoldText(true)
  mid.addView(title)

  local desc = TextView(activity)
  local modeLabel = ({ "跟随系统", "浅色", "暗色" })[themeMode + 1] or "浅色"
  desc.setText("当前：" .. modeLabel)
  desc.setTextSize(12)
  desc.setTextColor(Color.parseColor(C.onSurfaceVar))
  local dlp = LinearLayout.LayoutParams(-2, -2)
  dlp.topMargin = dp(3)
  mid.addView(desc, dlp)

  -- 三选一分段控件：跟随系统 / 浅色 / 暗色
  local seg = LinearLayout(activity)
  seg.setOrientation(0)
  seg.setPadding(dp(3), dp(3), dp(3), dp(3))
  seg.setBackground(drawable(C.surfaceContainer, 100))
  local sglp = LinearLayout.LayoutParams(-1, -2)
  sglp.topMargin = dp(14)
  body.addView(seg, sglp)

  local options = {
    { mode = 0, label = "跟随系统" },
    { mode = 1, label = "浅色" },
    { mode = 2, label = "暗色" },
  }
  for _, opt in ipairs(options) do
    local btn = LinearLayout(activity)
    btn.setGravity(Gravity.CENTER)
    btn.setClickable(true)
    local selected = (themeMode == opt.mode)
    btn.setBackground(drawable(selected and C.primary or "#00000000", 100))
    local blp = LinearLayout.LayoutParams(0, dp(38), 1)
    seg.addView(btn, blp)

    local bt = TextView(activity)
    bt.setText(opt.label)
    bt.setTextSize(13)
    bt.setTextColor(Color.parseColor(selected and C.onPrimary or C.onSurfaceVar))
    bt.getPaint().setFakeBoldText(selected)
    btn.addView(bt)

    btn.onClick = function()
      if themeMode ~= opt.mode and applyThemeMode then applyThemeMode(opt.mode) end
    end
  end

  -- 主题色：色板圆点选择
  local colorTitle = TextView(activity)
  colorTitle.setText("主题色")
  colorTitle.setTextSize(13)
  colorTitle.setTextColor(Color.parseColor(C.onSurface))
  colorTitle.getPaint().setFakeBoldText(true)
  local ctlp = LinearLayout.LayoutParams(-2, -2)
  ctlp.topMargin = dp(18)
  body.addView(colorTitle, ctlp)

  local colorRow = LinearLayout(activity)
  colorRow.setOrientation(0)
  colorRow.setGravity(Gravity.CENTER_VERTICAL)
  local crlp = LinearLayout.LayoutParams(-1, -2)
  crlp.topMargin = dp(10)
  body.addView(colorRow, crlp)

  for i, tc in ipairs(THEME_COLORS) do
    local swatch = LinearLayout(activity)
    swatch.setGravity(Gravity.CENTER)
    swatch.setClickable(true)
    local selected = (themeColorIndex == i)
    local ring = drawable(selected and C.primary or "#00000000", 100, selected and C.primary or C.outlineVariant, dp(2))
    swatch.setBackground(ring)
    local slp = LinearLayout.LayoutParams(dp(40), dp(40))
    if i > 1 then slp.leftMargin = dp(14) end
    colorRow.addView(swatch, slp)

    local dot = View(activity)
    local dotColor = darkMode and tc.dark or tc.light
    dot.setBackground(drawable(dotColor, 100))
    swatch.addView(dot, LinearLayout.LayoutParams(dp(28), dp(28)))

    swatch.onClick = function()
      if themeColorIndex ~= i and applyThemeColor then applyThemeColor(i) end
    end
  end

  local colorHint = TextView(activity)
  colorHint.setText("主题色 · " .. (THEME_COLORS[themeColorIndex] and THEME_COLORS[themeColorIndex].name or "天青"))
  colorHint.setTextSize(11)
  colorHint.setTextColor(Color.parseColor(C.faint))
  local chlp = LinearLayout.LayoutParams(-2, -2)
  chlp.topMargin = dp(8)
  body.addView(colorHint, chlp)

  parent.addView(card, LinearLayout.LayoutParams(-1, -2))
end

-- 设置页：自定义 HTTP 代理
closeProxyDialog = function()
  proxyDialogShown = false
  dialogHost.removeAllViews()
  dialogHost.setVisibility(View.GONE)
  pcall(function()
    local imm = activity.getSystemService(Context.INPUT_METHOD_SERVICE)
    imm.hideSoftInputFromWindow(activity.getWindow().getDecorView().getWindowToken(), 0)
  end)
end

openProxyDialog = function()
  if updateDialogShown and closeUpdateDialog then closeUpdateDialog() end
  local cfg = readProxyConfig()
  local enabled = cfg.enabled
  proxyDialogShown = true
  dialogHost.removeAllViews()

  local card = makeCard(26)
  card.setClickable(true)
  card.onClick = function() end

  local scroll = ScrollView(activity)
  scroll.setFillViewport(true)
  card.addView(scroll, FrameLayout.LayoutParams(-1, -2))

  local content = LinearLayout(activity)
  content.setOrientation(1)
  content.setPadding(dp(20), dp(20), dp(20), dp(18))
  scroll.addView(content, LinearLayout.LayoutParams(-1, -2))

  local title = TextView(activity)
  title.setText("自定义代理")
  title.setTextSize(21)
  title.setTextColor(Color.parseColor(C.onSurface))
  title.getPaint().setFakeBoldText(true)
  content.addView(title, LinearLayout.LayoutParams(-1, -2))

  local tip = TextView(activity)
  tip.setText("用于应用内更新与内置浏览器；实际效果取决于系统 WebView 的支持情况。")
  tip.setTextSize(12)
  tip.setTextColor(Color.parseColor(C.onSurfaceVar))
  tip.setLineSpacing(dp(3), 1)
  local tiplp = LinearLayout.LayoutParams(-1, -2)
  tiplp.topMargin = dp(6)
  content.addView(tip, tiplp)

  local enableRow = LinearLayout(activity)
  enableRow.setOrientation(0)
  enableRow.setGravity(Gravity.CENTER_VERTICAL)
  enableRow.setClickable(true)
  enableRow.setPadding(dp(2), dp(14), dp(2), dp(10))
  content.addView(enableRow, LinearLayout.LayoutParams(-1, -2))

  local enableCol = LinearLayout(activity)
  enableCol.setOrientation(1)
  enableRow.addView(enableCol, LinearLayout.LayoutParams(0, -2, 1))

  local enableTitle = TextView(activity)
  enableTitle.setText("启用代理")
  enableTitle.setTextSize(15)
  enableTitle.setTextColor(Color.parseColor(C.onSurface))
  enableTitle.getPaint().setFakeBoldText(true)
  enableCol.addView(enableTitle)

  local enableDesc = TextView(activity)
  enableDesc.setText(enabled and "已开启，应用内请求将通过代理" or "已关闭，使用系统默认网络")
  enableDesc.setTextSize(11)
  enableDesc.setTextColor(Color.parseColor(C.onSurfaceVar))
  local edlp = LinearLayout.LayoutParams(-2, -2)
  edlp.topMargin = dp(3)
  enableCol.addView(enableDesc, edlp)

  local sw = LinearLayout(activity)
  sw.setOrientation(0)
  sw.setGravity(Gravity.CENTER_VERTICAL)
  local swlp = LinearLayout.LayoutParams(dp(52), dp(32))
  swlp.leftMargin = dp(10)
  enableRow.addView(sw, swlp)

  local thumb = View(activity)
  sw.addView(thumb, LinearLayout.LayoutParams(dp(24), dp(24)))

  local function refreshSwitch()
    sw.setPadding(dp(enabled and 24 or 4), 0, dp(enabled and 4 or 24), 0)
    sw.setBackground(drawable(enabled and C.primary or C.switchOffTrack, 100))
    thumb.setBackground(drawable(enabled and C.onPrimary or C.switchOffThumb, 100))
    enableDesc.setText(enabled and "已开启，应用内请求将通过代理" or "已关闭，使用系统默认网络")
  end
  refreshSwitch()
  enableRow.onClick = function()
    enabled = not enabled
    refreshSwitch()
  end

  local function addField(parent, label, value, hint, kind)
    local wrap = LinearLayout(activity)
    wrap.setOrientation(1)
    local wlp = LinearLayout.LayoutParams(-1, -2)
    wlp.topMargin = dp(8)
    parent.addView(wrap, wlp)

    local cap = TextView(activity)
    cap.setText(label)
    cap.setTextSize(12)
    cap.setTextColor(Color.parseColor(C.onSurface))
    cap.getPaint().setFakeBoldText(true)
    wrap.addView(cap, LinearLayout.LayoutParams(-1, -2))

    local input = EditText(activity)
    input.setText(value or "")
    input.setHint(hint or "")
    input.setHintTextColor(Color.parseColor(C.hint))
    input.setTextSize(14)
    input.setTextColor(Color.parseColor(C.onSurface))
    input.setSingleLine(true)
    input.setBackground(drawable(C.surface, 12, C.outlineVariant))
    input.setPadding(dp(12), dp(10), dp(12), dp(10))
    if kind == "port" then
      input.setInputType(InputType.TYPE_CLASS_NUMBER)
    elseif kind == "password" then
      input.setInputType(InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PASSWORD)
    else
      input.setInputType(InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_URI)
    end
    local ilp = LinearLayout.LayoutParams(-1, -2)
    ilp.topMargin = dp(5)
    wrap.addView(input, ilp)
    return input
  end

  local hostInput = addField(content, "代理地址", cfg.host, "例如 127.0.0.1 或 proxy.example.com", "host")
  local portInput = addField(content, "端口", cfg.port, "例如 8080", "port")
  local userInput = addField(content, "账号（可选）", cfg.username, "代理需要认证时填写", "text")
  local passInput = addField(content, "密码（可选）", cfg.password, "代理需要认证时填写", "password")

  local function collectConfig()
    return {
      enabled = enabled,
      host = hostInput.getText().toString(),
      port = portInput.getText().toString(),
      username = userInput.getText().toString(),
      password = passInput.getText().toString(),
    }
  end

  local actions = LinearLayout(activity)
  actions.setOrientation(0)
  local alp = LinearLayout.LayoutParams(-1, -2)
  alp.topMargin = dp(18)
  content.addView(actions, alp)

  local testing = false
  local testBtn
  testBtn = detailButton("测试连接", false, function()
    if testing then return end
    local testCfg = collectConfig()
    testCfg.enabled = true
    local valid, msg = validateProxyConfig(testCfg)
    if not valid then
      Toast.makeText(activity, msg, Toast.LENGTH_SHORT).show()
      return
    end
    testing = true
    pcall(function() if testBtn then testBtn.setAlpha(0.5) end end)
    Toast.makeText(activity, "正在测试代理连接…", Toast.LENGTH_SHORT).show()
    testProxyConnection(testCfg, function(ok, result)
      testing = false
      pcall(function() if proxyDialogShown and testBtn then testBtn.setAlpha(1) end end)
      Toast.makeText(activity, result, Toast.LENGTH_LONG).show()
    end)
  end)
  local tlp = LinearLayout.LayoutParams(0, dp(48), 1)
  tlp.rightMargin = dp(8)
  actions.addView(testBtn, tlp)

  local cancelBtn = detailButton("取消", false, function()
    closeProxyDialog()
  end)
  local clp = LinearLayout.LayoutParams(0, dp(48), 1)
  actions.addView(cancelBtn, clp)

  local saveBtn = detailButton("保存设置", true, function()
    local nextCfg = collectConfig()
    local valid, msg = validateProxyConfig(nextCfg)
    if not valid then
      Toast.makeText(activity, msg, Toast.LENGTH_SHORT).show()
      return
    end
    if not saveProxyConfig(nextCfg) then
      Toast.makeText(activity, "保存失败，请稍后重试", Toast.LENGTH_SHORT).show()
      return
    end
    closeProxyDialog()
    Toast.makeText(activity, nextCfg.enabled and "代理设置已保存并启用" or "代理设置已保存，当前未启用", Toast.LENGTH_SHORT).show()
    if buildApp then buildApp() end
  end)
  local slp = LinearLayout.LayoutParams(-1, dp(50))
  slp.topMargin = dp(10)
  content.addView(saveBtn, slp)

  local lp = FrameLayout.LayoutParams(-1, -2)
  lp.leftMargin = dp(20)
  lp.rightMargin = dp(20)
  lp.gravity = Gravity.CENTER
  dialogHost.addView(card, lp)

  dialogHost.setAlpha(0)
  dialogHost.setVisibility(View.VISIBLE)
  dialogHost.animate().alpha(1).setDuration(180).start()

  card.setScaleX(0.94)
  card.setScaleY(0.94)
  card.setAlpha(0)
  card.animate().scaleX(1).scaleY(1).alpha(1).setDuration(220)
    .setInterpolator(DecelerateInterpolator()).start()

  pcall(function() dialogHost.requestFocus() end)
  pcall(function() hostInput.requestFocus() end)
end

local function addProxyEntry(parent)
  local cfg = readProxyConfig()
  local card = makeCard(20)
  card.setClickable(true)
  pcall(function()
    card.setRippleColor(ColorStateList.valueOf(Color.parseColor(C.rippleTint)))
  end)

  local row = LinearLayout(activity)
  row.setOrientation(0)
  row.setGravity(Gravity.CENTER_VERTICAL)
  row.setPadding(dp(14), dp(12), dp(14), dp(12))
  row.setMinimumHeight(dp(68))
  card.addView(row, FrameLayout.LayoutParams(-1, -2))

  local chip = LinearLayout(activity)
  chip.setGravity(Gravity.CENTER)
  chip.setBackground(drawable(C.badgeBg, 14))
  row.addView(chip, LinearLayout.LayoutParams(dp(44), dp(44)))
  addIcon(chip, "proxy", 20, accentTint(C.primary))

  local mid = LinearLayout(activity)
  mid.setOrientation(1)
  local mlp = LinearLayout.LayoutParams(0, -2, 1)
  mlp.leftMargin = dp(14)
  row.addView(mid, mlp)

  local title = TextView(activity)
  title.setText("网络代理")
  title.setTextSize(15)
  title.setTextColor(Color.parseColor(C.onSurface))
  title.getPaint().setFakeBoldText(true)
  mid.addView(title)

  local desc = TextView(activity)
  if cfg.enabled and cfg.host ~= "" then
    desc.setText("已启用 · " .. cfg.host .. ":" .. cfg.port)
  elseif cfg.host ~= "" then
    desc.setText("已关闭 · " .. cfg.host .. ":" .. cfg.port)
  else
    desc.setText("未配置 · 点按设置 HTTP 代理")
  end
  desc.setTextSize(11)
  desc.setTextColor(Color.parseColor(C.onSurfaceVar))
  desc.setSingleLine(true)
  desc.setEllipsize(TextUtils.TruncateAt.END)
  local dlp = LinearLayout.LayoutParams(-2, -2)
  dlp.topMargin = dp(3)
  mid.addView(desc, dlp)

  local pill = smallPill(cfg.enabled and "已启用" or "HTTP")
  local plp = LinearLayout.LayoutParams(-2, -2)
  plp.leftMargin = dp(8)
  row.addView(pill, plp)

  local chevDr = iconDrawable("chevron_right", 18, C.iconMuted)
  if chevDr then
    local chev = ImageView(activity)
    chev.setImageDrawable(chevDr)
    local clp = LinearLayout.LayoutParams(dp(18), dp(18))
    clp.leftMargin = dp(6)
    row.addView(chev, clp)
  end

  card.onClick = function()
    if openProxyDialog then openProxyDialog() end
  end

  local lp = LinearLayout.LayoutParams(-1, -2)
  lp.topMargin = dp(2)
  parent.addView(card, lp)
end

-- 设置页：M3 Expressive 检查更新卡片
local function addUpdateEntry(parent)
  local card = makeCard(24)
  card.setCardBackgroundColor(Color.parseColor(C.activeIndicator))
  card.setStrokeWidth(0)
  card.setClickable(true)
  pcall(function()
    card.setRippleColor(ColorStateList.valueOf(Color.parseColor(C.rippleTint)))
  end)

  local row = LinearLayout(activity)
  row.setOrientation(0)
  row.setGravity(Gravity.CENTER_VERTICAL)
  row.setPadding(dp(18), dp(16), dp(12), dp(16))
  card.addView(row, FrameLayout.LayoutParams(-1, -2))

  local iconWrap = LinearLayout(activity)
  iconWrap.setGravity(Gravity.CENTER)
  iconWrap.setBackground(drawable(C.badgeBg, 100))
  row.addView(iconWrap, LinearLayout.LayoutParams(dp(46), dp(46)))

  addIcon(iconWrap, "system_update", 22, C.primary)

  local col = LinearLayout(activity)
  col.setOrientation(1)
  local clp = LinearLayout.LayoutParams(0, -2, 1)
  clp.leftMargin = dp(14)
  clp.rightMargin = dp(8)
  row.addView(col, clp)

  local title = TextView(activity)
  title.setText("检查更新")
  title.setTextSize(15)
  title.setTextColor(Color.parseColor(C.onSurface))
  title.getPaint().setFakeBoldText(true)
  col.addView(title)

  local desc = TextView(activity)
  desc.setText("当前版本 v" .. APP_VERSION_NAME .. " · 点按检查")
  desc.setTextSize(11)
  desc.setTextColor(Color.parseColor(C.onSurfaceVar))
  local dlp = LinearLayout.LayoutParams(-2, -2)
  dlp.topMargin = dp(3)
  col.addView(desc, dlp)

  local arrowWrap = LinearLayout(activity)
  arrowWrap.setGravity(Gravity.CENTER)
  arrowWrap.setBackground(drawable(C.primary, 100))
  row.addView(arrowWrap, LinearLayout.LayoutParams(dp(36), dp(36)))
  addIcon(arrowWrap, "arrow_forward", 18, C.onPrimary)

  local lp = LinearLayout.LayoutParams(-1, -2)
  lp.topMargin = dp(16)
  parent.addView(card, lp)

  card.onClick = function()
    if checkForUpdate then checkForUpdate(true) end
  end
end

-- 设置页：意见反馈卡片（联系 GitHub dajieyu）
local function addFeedbackEntry(parent)
  local card = makeCard(24)
  card.setCardBackgroundColor(Color.parseColor(C.activeIndicator))
  card.setStrokeWidth(0)
  card.setClickable(true)
  pcall(function()
    card.setRippleColor(ColorStateList.valueOf(Color.parseColor(C.rippleTint)))
  end)

  local row = LinearLayout(activity)
  row.setOrientation(0)
  row.setGravity(Gravity.CENTER_VERTICAL)
  row.setPadding(dp(18), dp(16), dp(12), dp(16))
  card.addView(row, FrameLayout.LayoutParams(-1, -2))

  local iconWrap = LinearLayout(activity)
  iconWrap.setGravity(Gravity.CENTER)
  iconWrap.setBackground(drawable(C.badgeBg, 100))
  row.addView(iconWrap, LinearLayout.LayoutParams(dp(46), dp(46)))
  addIcon(iconWrap, "chat", 22, C.primary)

  local col = LinearLayout(activity)
  col.setOrientation(1)
  local clp = LinearLayout.LayoutParams(0, -2, 1)
  clp.leftMargin = dp(14)
  clp.rightMargin = dp(8)
  row.addView(col, clp)

  local title = TextView(activity)
  title.setText("意见反馈")
  title.setTextSize(15)
  title.setTextColor(Color.parseColor(C.onSurface))
  title.getPaint().setFakeBoldText(true)
  col.addView(title)

  local desc = TextView(activity)
  desc.setText("GitHub: dajieyu · 点按前往反馈")
  desc.setTextSize(11)
  desc.setTextColor(Color.parseColor(C.onSurfaceVar))
  local dlp = LinearLayout.LayoutParams(-2, -2)
  dlp.topMargin = dp(3)
  col.addView(desc, dlp)

  local arrowWrap = LinearLayout(activity)
  arrowWrap.setGravity(Gravity.CENTER)
  arrowWrap.setBackground(drawable(C.primary, 100))
  row.addView(arrowWrap, LinearLayout.LayoutParams(dp(36), dp(36)))
  addIcon(arrowWrap, "open_in_new", 18, C.onPrimary)

  local lp = LinearLayout.LayoutParams(-1, -2)
  lp.topMargin = dp(16)
  parent.addView(card, lp)

  card.onClick = function()
    openExternalBrowser(FEEDBACK_URL)
  end
end

-- 设置页：开源信息卡片（展示本应用使用的开源技术，不含外链）
local function addOpenSourceEntry(parent)
  local card = makeCard(24)
  local inner = LinearLayout(activity)
  inner.setOrientation(1)
  inner.setPadding(dp(18), dp(16), dp(18), dp(16))
  card.addView(inner, FrameLayout.LayoutParams(-1, -2))

  local head = LinearLayout(activity)
  head.setOrientation(0)
  head.setGravity(Gravity.CENTER_VERTICAL)
  inner.addView(head, LinearLayout.LayoutParams(-1, -2))

  local iconWrap = LinearLayout(activity)
  iconWrap.setGravity(Gravity.CENTER)
  iconWrap.setBackground(drawable(C.badgeBg, 100))
  head.addView(iconWrap, LinearLayout.LayoutParams(dp(46), dp(46)))
  addIcon(iconWrap, "code", 22, C.primary)

  local col = LinearLayout(activity)
  col.setOrientation(1)
  local clp = LinearLayout.LayoutParams(0, -2, 1)
  clp.leftMargin = dp(14)
  head.addView(col, clp)

  local title = TextView(activity)
  title.setText("开源")
  title.setTextSize(15)
  title.setTextColor(Color.parseColor(C.onSurface))
  title.getPaint().setFakeBoldText(true)
  col.addView(title)

  local desc = TextView(activity)
  desc.setText("本应用使用的开源技术")
  desc.setTextSize(11)
  desc.setTextColor(Color.parseColor(C.onSurfaceVar))
  local dlp = LinearLayout.LayoutParams(-2, -2)
  dlp.topMargin = dp(3)
  col.addView(desc, dlp)

  local items = {
    "Fusion App · 应用构建框架",
    "AndroLua / Lua · 脚本运行环境",
    "Material Design Icons · 矢量图标",
    "Android WebView · 网页内嵌",
  }
  for i = 1, #items do
    local line = TextView(activity)
    line.setText("• " .. items[i])
    line.setTextSize(12)
    line.setTextColor(Color.parseColor(C.onSurfaceVar))
    local llp = LinearLayout.LayoutParams(-1, -2)
    llp.topMargin = dp(6)
    inner.addView(line, llp)
  end

  local lp = LinearLayout.LayoutParams(-1, -2)
  lp.topMargin = dp(16)
  parent.addView(card, lp)
end

-- 设置页：关于入口（二级页内展示代注册 QQ联系 与 检查更新）
local function addAboutEntry(parent)
  local card = makeCard(20)
  card.setClickable(true)
  pcall(function()
    card.setRippleColor(ColorStateList.valueOf(Color.parseColor(C.rippleTint)))
  end)

  local row = LinearLayout(activity)
  row.setOrientation(0)
  row.setGravity(Gravity.CENTER_VERTICAL)
  row.setPadding(dp(14), dp(12), dp(14), dp(12))
  row.setMinimumHeight(dp(68))
  card.addView(row, FrameLayout.LayoutParams(-1, -2))

  local chip = LinearLayout(activity)
  chip.setGravity(Gravity.CENTER)
  chip.setBackground(drawable(C.badgeBg, 14))
  row.addView(chip, LinearLayout.LayoutParams(dp(44), dp(44)))
  addIcon(chip, "description", 20, accentTint(C.primary))

  local mid = LinearLayout(activity)
  mid.setOrientation(1)
  local mlp = LinearLayout.LayoutParams(0, -2, 1)
  mlp.leftMargin = dp(14)
  row.addView(mid, mlp)

  local title = TextView(activity)
  title.setText("关于")
  title.setTextSize(15)
  title.setTextColor(Color.parseColor(C.onSurface))
  title.getPaint().setFakeBoldText(true)
  mid.addView(title)

  local desc = TextView(activity)
  desc.setText("代注册 · 检查更新 · 意见反馈 · 开源")
  desc.setTextSize(11)
  desc.setTextColor(Color.parseColor(C.onSurfaceVar))
  local dlp = LinearLayout.LayoutParams(-2, -2)
  dlp.topMargin = dp(3)
  mid.addView(desc, dlp)

  local chevDr = iconDrawable("chevron_right", 18, C.iconMuted)
  if chevDr then
    local chev = ImageView(activity)
    chev.setImageDrawable(chevDr)
    row.addView(chev, LinearLayout.LayoutParams(dp(18), dp(18)))
  end

  card.onClick = function()
    local regGroup = groups[4]
    local regItem = regGroup and regGroup.items[1]
    if not regItem or not openDetail then return end
    local opts = {
      title = "关于",
      sub = "代注册",
      extra = function(content)
        addSectionHeader(content, "检查更新", C.primary)
        addUpdateEntry(content)

        addSectionHeader(content, "意见反馈", C.primary)
        addFeedbackEntry(content)

        addSectionHeader(content, "开源", C.primary)
        addOpenSourceEntry(content)

        addSectionHeader(content, "技术支持", C.primary)
        local techCard = makeCard(20)
        local techInner = LinearLayout(activity)
        techInner.setOrientation(1)
        techInner.setPadding(dp(16), dp(14), dp(16), dp(14))
        techCard.addView(techInner, FrameLayout.LayoutParams(-1, -2))
        local names = { "超级小爱", "Qoder CN", "大肥鱼" }
        for i = 1, #names do
          if i > 1 then
            local div = View(activity)
            div.setBackgroundColor(Color.parseColor(C.divider))
            local dlp = LinearLayout.LayoutParams(-1, dp(1))
            dlp.topMargin = dp(10)
            techInner.addView(div, dlp)
          end
          local ntv = TextView(activity)
          ntv.setText(names[i])
          ntv.setTextSize(13)
          ntv.setTextColor(Color.parseColor(C.onSurface))
          ntv.setGravity(Gravity.CENTER)
          local nlp = LinearLayout.LayoutParams(-1, -2)
          if i > 1 then nlp.topMargin = dp(10) end
          techInner.addView(ntv, nlp)
        end
        content.addView(techCard, LinearLayout.LayoutParams(-1, -2))
      end,
    }
    openDetail(regItem, regGroup, opts)
  end

  local lp = LinearLayout.LayoutParams(-1, -2)
  lp.topMargin = dp(2)
  parent.addView(card, lp)
end

addPageHeader(page2Ll, "下载渠道", "获取最新版 VRChat 安装包")
addVpnHint(page2Ll, 6)

-- 获取最新版本 VRChat 安装包：安卓 / iOS / VR 三大平台官方入口
local latestGroup = {
  name = "获取最新版本 VRChat 安装包",
  color = "3E7D4F",
  items = {
    { icon = "download", title = "安卓版本", desc = "Google Play 官方最新版", tag = "安卓", color = "3E7D4F",
      note = "VRChat 安卓官方最新版，需 Android 10+ 且至少 6GB 内存，可通过 Google Play 安装或更新。",
      url = "https://play.google.com/store/apps/details?id=com.vrchat.mobile.playstore&hl=zh" },
    { icon = "phone", title = "iOS 版本", desc = "App Store 官方最新版", tag = "iOS", color = "425066",
      note = "VRChat iOS 官方最新版，需 iOS 17+ 且至少 6GB 内存，可通过 App Store 安装或更新。",
      url = "https://apps.apple.com/us/app/vrchat/id6448578770" },
    { icon = "package", title = "VR 版本", desc = "PCVR / Quest / Pico 官方", tag = "VR", color = "065279",
      note = "VRChat 官方下载总入口，涵盖 PCVR（Steam / Viveport）与一体机（Meta Quest / Pico / Vive）等 VR 平台，选择对应设备获取最新版。",
      url = "https://hello.vrchat.com/" },
  },
}
addSectionHeader(page2Ll, "获取最新版本 VRChat 安装包", C.primary)
buildGroup(page2Ll, latestGroup, nil, true)

addSectionHeader(page2Ll, "其他下载渠道", C.primary)
buildGroup(page2Ll, groups[2], nil, true)
addPageFoot(page2Ll)

addPageHeader(page3Ll, "日志与状态", "版本更新内容与服务运行状态")
addVpnHint(page3Ll, 6)
buildGroup(page3Ll, groups[3], nil, true)
addPageFoot(page3Ll)

addPageHeader(page4Ll, "设置", "外观、网络代理与关于")
addSectionHeader(page4Ll, "外观", C.primary)
addAppearanceCard(page4Ll)
addSectionHeader(page4Ll, "网络", C.primary)
addProxyEntry(page4Ll)
addSectionHeader(page4Ll, "其他", C.primary)
addAboutEntry(page4Ll)

-- ===== 键盘弹出时隐藏底栏；关闭时延迟显示，避免 IME 收起过程闪现 =====
local decor = activity.getWindow().getDecorView()
local kbVisible = false
local barShowToken = 0
local BAR_SHOW_DELAY = 260

-- 窗口 / 系统栏统一成深色：IME 展开、收起时露出的过渡底色不再是白色
local function applyBars()
  pcall(function()
    local win = activity.getWindow()
    win.setBackgroundDrawable(ColorDrawable(Color.parseColor(C.surface)))
    win.setStatusBarColor(Color.parseColor(C.surface))
    win.setNavigationBarColor(Color.parseColor(C.surface))
    pcall(function() win.setNavigationBarContrastEnforced(false) end)
    local v = win.getDecorView()
    v.setBackgroundColor(Color.parseColor(C.surface))
    local flags = v.getSystemUiVisibility()
    local function clear(f, bit)
      if math.floor(f / bit) % 2 == 1 then return f - bit end
      return f
    end
    local function set(f, bit)
      if math.floor(f / bit) % 2 == 0 then return f + bit end
      return f
    end
    flags = clear(flags, 8192)   -- LIGHT_STATUS_BAR
    flags = clear(flags, 16)     -- LIGHT_NAVIGATION_BAR
    if not C.dark then
      -- 浅色主题：系统栏用深色图标
      flags = set(flags, 8192)
      flags = set(flags, 16)
    end
    v.setSystemUiVisibility(flags)
  end)
end
applyBars()

local function hideBottomBar()
  barShowToken = barShowToken + 1
  bottomBar.animate().cancel()
  bottomBar.setVisibility(View.GONE)
end

local function showBottomBarDelayed()
  barShowToken = barShowToken + 1
  local token = barShowToken
  bottomBar.postDelayed(Runnable{
    run = function()
      if token ~= barShowToken or kbVisible then return end
      if bottomBar.getVisibility() == View.VISIBLE then return end
      bottomBar.animate().cancel()
      bottomBar.setAlpha(0)
      bottomBar.setTranslationY(dp(18))
      bottomBar.setVisibility(View.VISIBLE)
      bottomBar.animate().alpha(1).translationY(0).setDuration(180)
        .setInterpolator(DecelerateInterpolator()).start()
    end,
  }, BAR_SHOW_DELAY)
end

-- 点搜索框时先收底栏，不等系统布局回调，避免 IME 展开瞬间露出底栏白边
searchBox.setOnFocusChangeListener(function(v, hasFocus)
  if hasFocus then hideBottomBar() end
end)
searchBox.setOnClickListener(function()
  hideBottomBar()
end)

decor.getViewTreeObserver().addOnGlobalLayoutListener(function()
  local r = Rect()
  decor.getWindowVisibleDisplayFrame(r)
  local dm = activity.getResources().getDisplayMetrics()
  local shown = (dm.heightPixels - (r.bottom - r.top)) > dm.heightPixels * 0.2
  if shown == kbVisible then return end
  kbVisible = shown
  -- IME 过渡帧里系统可能短暂恢复默认系统栏配色，这里重新压回当前主题
  applyBars()
  if shown then
    hideBottomBar()
  else
    showBottomBarDelayed()
  end
end)

searchBox.setOnEditorActionListener(function(v, actionId, event)
  local imm = activity.getSystemService(Context.INPUT_METHOD_SERVICE)
  imm.hideSoftInputFromWindow(v.getWindowToken(), 0)
  return true
end)

-- ===== 底栏 Tab =====
local pages = { page1, page2, page3, page4 }
local tabs = {}

-- 胶囊背景：水波纹被限制在图标胶囊内，宽度贴合图标，不再横贯整行
local function capsuleBg(on)
  local content = drawable(on and C.activeIndicator or "#00000000", 100)
  local ok, d = pcall(function()
    local mask = drawable("#FFFFFFFF", 100)
    return RippleDrawable(ColorStateList.valueOf(Color.parseColor(C.rippleTint)), content, mask)
  end)
  if ok and d then return d end
  return content
end

selectTab = function(idx)
  activeTabIndex = idx
  for i, t in ipairs(tabs) do
    local on = (i == idx)
    t.iconWrap.setBackground(capsuleBg(on))
    local colHex = on and C.primary or C.onSurfaceVar
    t.iconIv.setImageDrawable(iconDrawable(t.iconName, on and 24 or 22, colHex))
    t.labelTv.setTextColor(Color.parseColor(colHex))
    pages[i].setVisibility(on and View.VISIBLE or View.GONE)
    if on then pages[i].scrollTo(0, 0) end
  end
end

-- 底栏使用纯矢量 Path 图标，彻底摆脱对 /sdcard/Download/MaterialIcons-Regular.ttf 的依赖
local tabDefs = {
  { iconName = "home", label = "首页" },
  { iconName = "download", label = "下载" },
  { iconName = "chart", label = "状态" },
  { iconName = "settings", label = "设置" },
}

for i, def in ipairs(tabDefs) do
  local tab = LinearLayout(activity)
  tab.setOrientation(1)
  tab.setGravity(Gravity.CENTER)
  tab.setClickable(true)
  -- 去掉整行按压高亮，点击反馈只在图标胶囊上显示
  pcall(function() tab.setBackground(drawable("#00000000", 0)) end)
  local tlp = LinearLayout.LayoutParams(0, -2, 1)
  bottomBar.addView(tab, tlp)

  -- 图标胶囊（选中指示器）：左右缩到贴近图标，只有点它才切换并显示点击动画
  local iconWrap = LinearLayout(activity)
  iconWrap.setOrientation(0)
  iconWrap.setGravity(Gravity.CENTER)
  iconWrap.setClickable(true)
  iconWrap.setPadding(dp(10), dp(6), dp(10), dp(6))
  iconWrap.setBackground(drawable("#00000000", 100))
  tab.addView(iconWrap)

  local iconIv = ImageView(activity)
  iconIv.setImageDrawable(iconDrawable(def.iconName, 22, C.onSurfaceVar))
  iconWrap.addView(iconIv, LinearLayout.LayoutParams(dp(22), dp(22)))

  -- 标签
  local labelTv = TextView(activity)
  labelTv.setText(def.label)
  labelTv.setTextSize(11)
  labelTv.setTextColor(Color.parseColor(C.onSurfaceVar))
  local llp = LinearLayout.LayoutParams(-2, -2)
  llp.topMargin = dp(2)
  tab.addView(labelTv, llp)

  tabs[i] = { iconWrap = iconWrap, iconIv = iconIv, iconName = def.iconName, labelTv = labelTv }
  local idx = i
  -- 整行可点击切换；缩放点击动画只在点击椭圆形图标时显示
  iconWrap.onClick = function()
    pcall(function()
      iconWrap.animate().scaleX(0.85).scaleY(0.85).setDuration(80).start()
      iconWrap.postDelayed(Runnable{
        run = function()
          pcall(function()
            iconWrap.animate().scaleX(1).scaleY(1).setDuration(160).start()
          end)
        end,
      }, 90)
    end)
    selectTab(idx)
  end
  tab.onClick = function() selectTab(idx) end
end

selectTab(activeTabIndex)

-- ===== 首页搜索过滤 =====
local function filterCards(keyword)
  keyword = string.lower(keyword or "")
  local active = (keyword ~= "")
  local totalShown = 0

  for _, section in ipairs(tracked) do
    local groupHit = active and string.find(string.lower(section.name), keyword, 1, true) ~= nil
    local shown = 0
    local prevVisible = false
    for _, e in ipairs(section.entries) do
      local it = e.item
      local hit = (not active) or groupHit
      if not hit then
        hit = string.find(string.lower(it.title), keyword, 1, true) ~= nil
           or string.find(string.lower(it.desc), keyword, 1, true) ~= nil
           or (it.tag and string.find(string.lower(it.tag), keyword, 1, true) ~= nil)
      end
      e.row.setVisibility(hit and View.VISIBLE or View.GONE)
      if e.divider then
        e.divider.setVisibility((hit and prevVisible) and View.VISIBLE or View.GONE)
      end
      if hit then shown = shown + 1 end
      prevVisible = hit
    end
    section.card.setVisibility(shown > 0 and View.VISIBLE or View.GONE)
    if section.header then
      section.header.setVisibility(shown > 0 and View.VISIBLE or View.GONE)
    end
    totalShown = totalShown + shown
  end

  emptyView.setVisibility((active and totalShown == 0) and View.VISIBLE or View.GONE)
end

searchBox.addTextChangedListener({
  beforeTextChanged = function(s, a, b, c) end,
  onTextChanged = function(s, start, before, count)
    filterCards(s ~= nil and s.toString() or "")
  end,
  afterTextChanged = function(s) end,
})

-- ===== 状态栏 / 导航栏配色（跟随主题）=====
pcall(function()
  activity.getWindow().setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE)
end)
applyBars()

-- ===== 启动后：套用远程地址 → 弹公告提醒 → 关闭后静默检查更新 =====
pcall(function() applyRemoteUrlOverride() end)
pcall(function()
  page1Ll.postDelayed(Runnable{
    run = function()
      if autoCheckDone then return end
      autoCheckDone = true
      if maybeShowNoticeDialog then
        maybeShowNoticeDialog(function(showed)
          if showed then
            pendingAutoCheck = true
          elseif checkForUpdate then
            checkForUpdate(false)
          end
        end)
      elseif checkForUpdate then
        checkForUpdate(false)
      end
    end,
  }, 900)
end)
end

buildApp()
