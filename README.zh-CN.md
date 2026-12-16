<p align="center"><img src="docs/images/trace.svg" width="270" alt=""></p>

<h1 align="center">Steady</h1>

<p align="center">从 Mac 菜单栏减少 Wi-Fi 延迟尖峰。</p>

<p align="center">
  <strong><a href="https://github.com/SI-RUI-ZHANG/Steady/releases/download/v0.1.0-beta.2/Steady-zh.dmg">下载 Mac 版 ↓</a></strong>
  &nbsp; · &nbsp; <a href="#安装">命令行安装</a>
  &nbsp; · &nbsp; <a href="README.md">English</a>
</p>

<p align="center"><sub>0.1.0 Beta 2 &nbsp; · &nbsp; macOS 13+ &nbsp; · &nbsp; Apple 芯片与 Intel</sub></p>

<p align="center">
  <img src="docs/images/menu-zh-light.png" width="48%" alt="浅色外观，低延迟模式关闭，Wi-Fi 波形出现周期性尖峰">
  &nbsp;
  <img src="docs/images/menu-zh-dark.png" width="48%" alt="深色外观，低延迟模式开启，出现 AirDrop 提示，Wi-Fi 波形趋于平稳">
</p>

<p align="center"><sub>SwiftUI 界面预览 · 左侧关闭低延迟模式，右侧开启 · 每张图回放 15 秒本地 Wi-Fi 实测数据</sub></p>

## 为什么做 Steady？

用 Skydive 控制 Mac 时，我总看到「Slow connection」。

我排查了好一阵子 VPN，后来才发现，光是 ping 一下自己的路由器，延迟就能跳到 90 毫秒。

关掉 Apple Wireless Direct Link（AWDL），这种周期性的尖峰就消失了。可过一会儿，macOS 又会把它打开。

我自己还常用隔空投送，干脆在菜单栏里做了个开关。

## 安装

[下载最新版](https://github.com/SI-RUI-ZHANG/Steady/releases/tag/v0.1.0-beta.2)，打开 `Steady-zh.dmg`，将 **Steady** 拖到右边的「应用程序」。从「应用程序」打开 Steady，点击菜单栏里的波形图标。

如果已安装旧版，请先退出 Steady，再替换旧版本。

<details>
<summary>命令行安装</summary>

将以下命令粘贴到终端，即可下载 Steady、校验 SHA-256 并安装到 <code>~/Applications</code>。

```sh
(
  set -e
  dest="$HOME/Applications"
  if [ -e "$dest/Steady.app" ] || [ -e /Applications/Steady.app ]; then
    echo "Steady is already installed." >&2
    exit 1
  fi
  tmp=$(mktemp -d)
  trap 'rm -r "$tmp"' EXIT
  cd "$tmp"
  curl -fLsS --proto '=https' -o Steady.zip https://github.com/SI-RUI-ZHANG/Steady/releases/download/v0.1.0-beta.2/Steady.zip
  echo 'a16a95ff587cd48cc32ca565f0ced4f0e3ff6536fa9be60caaabebd951bf347e  Steady.zip' | shasum -a 256 -c -
  ditto -xk Steady.zip .
  codesign --verify --strict Steady.app
  mkdir -p "$dest"
  mv -n Steady.app "$dest/"
  open "$dest/Steady.app"
)
```

</details>

## 使用

点击菜单栏的波形图标，打开「低延迟模式」。菜单底部显示最近 15 秒 Mac 到路由器的延迟。

低延迟模式开启时，隔空投送和随航可能不可用。关掉开关或退出 Steady 即可恢复 AWDL。

## 有用吗？

我用同一台 Mac 持续 ping 路由器，统计有多少次延迟超过 30 毫秒。对比两次测试**各自最后 35 秒**，默认模式下有 32 次，暂停 AWDL 后有 2 次。

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/spikes-zh-dark.png">
  <img src="docs/images/spikes-zh.png" width="840" alt="各阶段最后 35 秒的网关延迟。默认模式下 249 次 ping 中有 32 次超过 30 毫秒，低延迟模式下 251 次中有 2 次。">
</picture>

<details>
<summary>完整测试结果（含切换初期）</summary>

两次测试使用同一台 Mac 和同一个 Wi-Fi 路由器，每秒 ping 约 7 次。两条波形的刻度相同，虚线标出 30 毫秒。

主图没有覆盖暂停 AWDL 后最初的波动。这一阶段全程有 22 次 ping 超过 30 毫秒，其中 **20 次集中在第 5 至 10 秒**，恰逢 Mac 扫描 Wi-Fi 网络。现有记录无法确认这次扫描是否由切换引起。

| 完整测试 | 默认模式 | 低延迟模式 |
| --- | ---: | ---: |
| 时长 | 35.2 秒 | 59.7 秒 |
| 超过 30 毫秒的次数 | 32 / 251（12.7%） | 22 / 428（5.1%） |
| 中位数 | 4.9 ms | 3.9 ms |
| 第 95 百分位 | 69 ms | 33 ms |
| 最高延迟 | 97 ms | 169 ms |

按完整记录计算，两次超过 30 毫秒的 ping 之间，最长间隔从 2.1 秒增加到 30.6 秒。测试只覆盖这台 Mac 到路由器的本地 Wi-Fi 链路，没有测量 Skydive 的响应时间。

</details>

<details>
<summary>工作原理</summary>

隔空投送、随航等功能和日常上网共用 Mac 的无线硬件。为了使用 AWDL 而切换信道时，发往路由器的数据可能会短暂停顿。

低延迟模式会关闭 `awdl0` 接口。如果 macOS 自动打开它，Steady 会再次关闭。使用前请先退出其他 AWDL 工具。

</details>

<details>
<summary>权限</summary>

每次启动后首次开启低延迟模式时，macOS 会请求管理员授权。Steady 不保存密码。访问本地网络的权限用于测量到路由器的延迟，收起菜单后停止采样。

</details>

<details>
<summary>从源码构建</summary>

构建通用版需要 Swift 6、macOS 命令行工具和用于打包的 [uv](https://docs.astral.sh/uv/)。中英文磁盘映像和 ZIP 文件包含同一个应用，输出到 <code>dist/</code>。

```sh
swift run MenuChecks
bash Packaging/package.sh
```

需要公证时，将 <code>SIGN_IDENTITY</code> 设为 Developer ID Application 签名身份，<code>NOTARY_PROFILE</code> 设为 notarytool 钥匙串配置名称。两者均未设置时，脚本生成临时签名的测试版。

</details>

[MIT 许可证](LICENSE) · © 2026 Sirui Zhang
