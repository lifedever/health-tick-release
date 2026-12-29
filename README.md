<p align="center">
  <img src="logo.svg" width="128" height="128" alt="HealthTick Logo">
</p>

<h1 align="center">HealthTick 健康打卡</h1>

<p align="center">
  <strong>macOS 菜单栏久坐提醒工具</strong><br>
  久坐提醒 · 强制休息 · 习惯养成
</p>

<p align="center">
  <a href="https://github.com/lifedever/health-tick-release/releases/latest">
    <img src="https://img.shields.io/github/v/release/lifedever/health-tick-release?style=flat-square&color=34D399&label=%E6%9C%80%E6%96%B0%E7%89%88%E6%9C%AC" alt="Latest Release">
  </a>
  <a href="https://github.com/lifedever/health-tick-release/releases">
    <img src="https://img.shields.io/github/downloads/lifedever/health-tick-release/total?style=flat-square&color=7C3AED&label=%E4%B8%8B%E8%BD%BD%E6%AC%A1%E6%95%B0" alt="Downloads">
  </a>
  <img src="https://img.shields.io/badge/platform-macOS%2014%2B-blue?style=flat-square" alt="Platform">
  <a href="https://www.gnu.org/licenses/gpl-3.0.html">
    <img src="https://img.shields.io/badge/license-GPL--3.0-blue?style=flat-square" alt="License">
  </a>
</p>

<p align="center">
  <a href="https://github.com/lifedever/health-tick-release/releases/latest">
    ⬇️ <strong>点击下载最新版本</strong>
  </a>
  &nbsp;&nbsp;|&nbsp;&nbsp;
  <a href="https://lifedever.github.io/sponsor/">
    💖 <strong>捐赠支持</strong>
  </a>
</p>

---

## ✨ 功能特色

| 功能 | 说明 |
|------|------|
| 🕐 **智能计时** | 自定义工作时长（1-120 分钟）和休息时长（1-15 分钟） |
| 💪 **强制休息** | 休息时弹窗提醒，支持右上角 / 左上角 / 屏幕中央 / 全屏强制 |
| 🔍 **操作检测** | 休息期间检测到键鼠操作自动暂停倒计时，确保真正休息 |
| 🌇 **下班提醒** | 在「作息 → 工作时间」中开启，按每天首次键鼠操作时间和设定工时提醒下班，精确到分钟 |
| 🎯 **每日目标** | 设定每天休息次数目标，追踪完成进度；已提前休息可直接补记 |
| 🔥 **连续打卡** | 记录连续达标天数，激励持续坚持 |
| 🏆 **徽章系统** | 18 枚徽章等你解锁，连续打卡 + 累计打卡双线激励 |
| 📊 **数据统计** | 7 天柱状图、30 天热力图、周/月达标率一目了然 |
| 📌 **菜单栏常驻** | 轻量运行，不打扰工作 |
| 🔄 **自动更新** | 启动时自动检查新版本 |

### 下班提醒

开启时选择每天的工作时长。例如，首次键鼠操作在 09:12，工时设为 8 小时 30 分钟，工作日会在 17:42 提醒。午休和暂停也计入这段时间。固定工作时间仍控制专注计时器和日计划。

HealthTick 每个本地自然日记录一次运行期间检测到的首次键鼠操作。重启后沿用当天的打卡时间，非工作日只记录、不提醒。上班打卡时间保存在本机 SQLite 中，不记录输入内容，也不随 JSON 导出。「重置数据」会一并清除上班打卡记录。

## 📸 截图

<table><tr>
<td><img src="screenshot.png" width="400" alt="HealthTick 菜单栏"></td>
<td><img src="screenshot-settings.png" width="400" alt="HealthTick 设置"></td>
</tr></table>

## 📥 安装

### 方式一：Homebrew（推荐）

```bash
brew tap lifedever/tap
brew install --cask health-tick
```

后续更新：

```bash
brew upgrade --cask health-tick
```

### 方式二：手动下载

前往 [Releases](https://github.com/lifedever/health-tick-release/releases/latest) 页面下载 `.dmg` 文件，打开后将 HealthTick 拖入 Applications 文件夹。

> 💡 首次打开可能提示"无法验证开发者"，请前往 **系统设置 → 隐私与安全性** 点击"仍要打开"。

## 🛠️ 从源码构建

需要 macOS 14+、Swift 5.9+。

```bash
git clone https://github.com/lifedever/health-tick-release.git
cd health-tick-release
swift build -c release
```

## 💻 系统要求

- macOS 14 (Sonoma) 或更高版本
- Apple Silicon / Intel 均支持

## 💖 捐赠支持

如果 HealthTick 对你有帮助，欢迎[捐赠支持](https://lifedever.github.io/sponsor/)开发者持续维护。

## 📄 许可证

本项目采用 [GPL-3.0](https://www.gnu.org/licenses/gpl-3.0.html) 许可证。

你可以自由使用、修改和分发本项目代码，但衍生作品**必须以相同协议开源**。

## 💬 反馈

遇到问题或有建议？欢迎在 [Issues](https://github.com/lifedever/health-tick-release/issues) 中反馈。

---

<p align="center">
  Made with ❤️ for your health
</p>
