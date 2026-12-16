<p align="center"><img src="docs/images/trace.svg" width="270" alt=""></p>

<h1 align="center">Steady</h1>

<p align="center">A small menu bar app that helps reduce Wi-Fi latency spikes on macOS.</p>

<p align="center">
  <strong><a href="https://github.com/SI-RUI-ZHANG/Steady/releases/download/v0.1.0-beta.2/Steady.dmg">Download for Mac ↓</a></strong>
  &nbsp; · &nbsp; <a href="#installation">Install from Terminal</a>
  &nbsp; · &nbsp; <a href="README.zh-CN.md">简体中文</a>
</p>

<p align="center"><sub>0.1.0 Beta 2 &nbsp; · &nbsp; macOS 13+ &nbsp; · &nbsp; Apple silicon and Intel</sub></p>

<p align="center">
  <img src="docs/images/menu-light.png" width="48%" alt="Light appearance with Low Latency Mode off and recurring spikes in the Wi-Fi trace">
  &nbsp;
  <img src="docs/images/menu-dark.png" width="48%" alt="Dark appearance with Low Latency Mode on, an AirDrop warning and a steadier Wi-Fi trace">
</p>

<p align="center"><sub>SwiftUI previews · Low Latency Mode off and on · 15 seconds of recorded Wi-Fi latency in each</sub></p>

## Why I built this

Skydive kept telling me I had a slow connection.

I spent a while debugging my VPN before realizing I was getting 90 ms ping spikes to my own router.

The regular spikes went away when I turned off Apple Wireless Direct Link (AWDL). Then macOS turned it back on.

I still use AirDrop, though. So I made a little menu bar app to switch it on and off.

<a name="install"></a>

## Installation

[Download the latest release](https://github.com/SI-RUI-ZHANG/Steady/releases/tag/v0.1.0-beta.2), open `Steady.dmg` and drag **Steady** onto **Applications**. Open Steady from Applications, then click the waveform in the menu bar.

Updating? Quit Steady first, then replace the old copy.

<details>
<summary>Install from Terminal</summary>

Paste this into Terminal to download Steady, check its SHA-256 checksum and install it in <code>~/Applications</code>.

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

## Usage

Click the waveform in your menu bar and turn on **Low Latency Mode**. The graph shows your ping to the router over the last 15 seconds.

AirDrop and Sidecar may be unavailable while Low Latency Mode is on. Turn it off or quit Steady to restore AWDL.

## Does it work?

I pinged my router and counted how often a reply took more than 30 ms. In the **last 35 seconds of each run**, that happened 32 times with AWDL on and twice with it off.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/spikes-dark.png">
  <img src="docs/images/spikes.png" width="840" alt="Router latency in the last 35 seconds of each run. 32 of 249 pings crossed the 30 ms line with AWDL on, versus 2 of 251 with AWDL off.">
</picture>

<details>
<summary>Full results, including the first few seconds</summary>

I used the same Mac and Wi-Fi router throughout, sending about seven pings a second. Both traces use the same scale. The dotted line marks 30 ms.

The chart leaves out a burst of slow replies just after I paused AWDL. **20 of the 22** pings above 30 ms in that run came between seconds 5 and 10, while the Mac was scanning for Wi-Fi networks. I couldn't tell whether switching AWDL off triggered the scan.

| Full run | Default | Low latency |
| --- | ---: | ---: |
| Duration | 35.2 s | 59.7 s |
| Pings over 30 ms | 32 of 251 (12.7%) | 22 of 428 (5.1%) |
| Median | 4.9 ms | 3.9 ms |
| 95th percentile | 69 ms | 33 ms |
| Highest ping | 97 ms | 169 ms |

The longest gap between pings over 30 ms was 2.1 seconds with AWDL on and 30.6 seconds with it off. This test measured local Wi-Fi latency on one Mac. I didn't time Skydive itself.

</details>

<details>
<summary>How it works</summary>

AirDrop and Sidecar share your Mac’s Wi-Fi radio with your regular network connection. Switching channels for AWDL can briefly delay traffic to your router.

Steady brings the `awdl0` interface down and watches for macOS to bring it back up while Low Latency Mode is on. Quit other AWDL utilities before using Steady.

</details>

<details>
<summary>Permissions</summary>

macOS asks for administrator approval the first time you turn on Low Latency Mode after each launch. Steady stores no passwords. Local network access lets it ping your router while the menu is open.

</details>

<details>
<summary>Building from source</summary>

The universal build uses Swift 6, the macOS command line tools and [uv](https://docs.astral.sh/uv/) for packaging. The English and Chinese disk images and the ZIP contain the same app and are written to <code>dist/</code>.

```sh
swift run MenuChecks
bash Packaging/package.sh
```

For a notarized build, set <code>SIGN_IDENTITY</code> to your Developer ID Application identity and <code>NOTARY_PROFILE</code> to the name of your notarytool keychain profile. Without either variable, the script builds an ad hoc test app.

</details>

[MIT License](LICENSE) · © 2026 Sirui Zhang
