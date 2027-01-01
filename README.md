# ImmortalWrt 24.10 x86_64 软路由云端自动编译工程

本项目通过 **GitHub Actions** 云端自动编译适配 `x86_64` 软路由的 **ImmortalWrt 24.10** 固件，无需在本机安装 WSL / Docker / Linux 环境。

## 预设规格

| 项目 | 配置 |
| --- | --- |
| 固件基线 | ImmortalWrt `openwrt-24.10`（`opkg` 包管理） |
| 目标架构 | `x86/64`（`generic`，内置 Intel I225/I226/igb/e1000e/ixgbe、Realtek r8125/r8126/r8168、VirtIO、VMXNET3 等网卡驱动） |
| 默认登录 IP | `192.168.5.1` |
| 默认用户名 / 密码 | `root` / `root` |
| 内置插件 | **PassWall**（含 Xray、Sing-box、Hysteria、Shadowsocks-Rust、Simple-Obfs、V2ray-Plugin、Geodata/Geoview、HAProxy）、**OpenClash**（预置最新 Mihomo `compatible` 内核及 `Country.mmdb` / `GeoIP.dat` / `GeoSite.dat`）、**TTYD 网页终端** |
| DNS / 代理依赖 | 已将 `dnsmasq` 替换为 `dnsmasq-full`（启用 `nftset`） |
| 分区大小 | Boot `64 MB`，RootFS `1024 MB`（SquashFS） |
| 输出文件 | `image.iso`（BIOS）、`image-efi.iso`（BIOS+UEFI 双引导）、`combined-efi.img.gz`（UEFI 写盘推荐）、`combined.img.gz`（BIOS 写盘） |

## 使用步骤（3 步完成云端编译）

### 第 1 步：上传到你的 GitHub 仓库
1. 在 GitHub 上新建一个仓库（公开或私有均可，例如 `my-openwrt-x86`）。
2. 将本目录（包括隐藏的 `.github` 文件夹和 `.gitattributes`）全部上传到该仓库根目录。
   - **方法 A（网页上传）**：注意浏览器拖拽可能漏掉 `.github` 隐藏目录，请确保 `.github/workflows/build-immortalwrt-x86.yml` 已存在（可在仓库里点 **Add file -> Create new file**，输入 `.github/workflows/build-immortalwrt-x86.yml` 后粘贴内容）。
   - **方法 B（Git 命令行，推荐）**：
     ```bash
     git init
     git add .
     git commit -m "Initial ImmortalWrt x86_64 builder"
     git branch -M main
     git remote add origin https://github.com/<你的用户名>/<仓库名>.git
     git push -u origin main
     ```

### 第 2 步：运行 GitHub Actions 编译
1. 打开仓库页面 → 点击顶部 **Actions** 标签页。
2. 在左侧选择 **Build ImmortalWrt 24.10 x86_64 ISO**。
3. 点击右侧 **Run workflow**：
   - 可保持默认参数（`lan_ip`: `192.168.5.1`，`root_password`: `root`，`branch`: `openwrt-24.10`，`create_release`: 勾选）。
   - 点击 **Run workflow** 开始编译。
4. 首次编译包含 Go/Rust 依赖（Xray、Sing-box、Shadowsocks-Rust 等），通常耗时 **40～90 分钟**。

### 第 3 步：下载 ISO 与 IMG.GZ 固件
编译完成后有两种下载方式：
- **Releases（推荐，直接是独立 `.iso` / `.img.gz` 文件）**：进入仓库右侧 **Releases** 页面下载。
- **Actions Artifacts**：进入对应运行记录页面底部的 **Artifacts** 下载压缩包。

## 目录结构

```text
openwrt-x86-builder/
├── .github/workflows/build-immortalwrt-x86.yml   # GitHub Actions 编译工作流
├── .gitattributes                                # 强制 LF 换行符，避免 Windows CRLF 导致脚本报错
├── config/x86_64.config                          # ImmortalWrt 精简种子配置
├── scripts/
│   ├── fetch-cores.sh                            # 下载 Mihomo compatible 内核及 GeoData 规则库
│   └── customize.sh                              # 修改默认 IP (192.168.5.1) 与 root 密码哈希，合并 files/
├── files/etc/uci-defaults/99-custom-settings     # 首次启动初始化脚本（中文、时区、安全默认值）
└── README.md
```

## 重要使用注意事项

1. **ISO 与 IMG.GZ 怎么选**：
   - `*-image-efi.iso` / `*-image.iso`：适合虚拟机 ISO 挂载启动、Ventoy 或刻录盘 Live 引导。注意 OpenWrt 原生 Live ISO 的特点是不适合长期直接作为主路由持久化存储。
   - **生产环境长期使用（物理软路由 / PVE / VMware / ESXi）强烈建议直接写入 `*-squashfs-combined-efi.img.gz`**（使用 Rufus / balenaEtcher / `dd` 写入硬盘或转换为虚拟磁盘），可完整保存所有配置与节点订阅。
2. **PassWall 与 OpenClash 共存**：
   - 两者均已完整内置，但为防止冲突，首次启动默认都是**关闭**状态。
   - 实际使用时请**二选一**开启透明代理，不要同时开启，否则会出现 DNS / `nftables` / `tproxy` 规则抢占导致断网。
3. **OpenClash 内核与规则**：
   - 已预置 `mihomo-linux-amd64-compatible` 内核至 `/etc/openclash/core/clash_meta`（兼容包括 J1900 / 老 Atom 等无 AVX2 指令集的 x86_64 CPU），以及 `Country.mmdb`、`GeoIP.dat`、`GeoSite.dat`。
4. **安全提示**：
   - `root` / `root` 为弱密码，首次配置完成后建议立即在后台或 SSH 中修改密码。
5. **自定义修改**：
   - 如需增删插件，直接编辑 `config/x86_64.config`。
   - 如需更换 IP/密码，无需改代码，在 **Run workflow** 弹窗里直接修改 `lan_ip` / `root_password` 即可。
