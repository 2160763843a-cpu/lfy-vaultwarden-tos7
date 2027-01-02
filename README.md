# Vaultwarden（社区打包版）— TerraMaster TOS 7 Docker 应用

> **非官方与免责声明**：本应用（App ID: `lfy-vaultwarden`，发布者：`LFY`）由第三方开发者基于开源项目 **Vaultwarden**（GNU AGPL-3.0 许可证）打包适配 TerraMaster TOS 7，**非官方出品，且与 Bitwarden 或 Bitwarden, Inc. 无任何关联**（Unofficial third-party package; **not affiliated with Bitwarden, Inc.**）。
>
> - 上游开源仓库：<https://github.com/dani-garcia/vaultwarden>（AGPL-3.0）
> - 上游文档（Wiki）：<https://github.com/dani-garcia/vaultwarden/wiki>
> - 官方容器镜像：`vaultwarden/server:1.38.0`（Docker Hub，支持 `linux/amd64` 与 `linux/arm64`，内置 Web Vault `v2026.11.5`）
> - **原样分发声明**：本打包工程仅原样引用并分发上游 Docker Hub 官方镜像 `vaultwarden/server:1.38.0`，**未对上游源码或镜像内容进行任何修改、重新编译或二次封装**。

## 简介

Vaultwarden 是一款使用 Rust 编写的轻量级自托管密码管理服务端，兼容 Bitwarden 官方桌面端、移动端、浏览器扩展客户端及内置 Web Vault，所有加密密码库与附件均保存在您的本地 TerraMaster NAS 中：

- 兼容 Bitwarden 客户端 API（桌面端、iOS/Android、浏览器扩展与 CLI）
- 支持个人密码库、加密附件、Send 临时分享与网站图标缓存
- 支持组织、集合与家庭/小团队密码共享、紧急访问
- 支持双因素认证（TOTP 身份验证器、邮件、FIDO2 WebAuthn、YubiKey、Duo）
- 轻量高效，内置 SQLite 数据库与可选管理后台（`/admin`）

> 商标与非关联说明：本应用及上游 Vaultwarden 项目均**与 Bitwarden, Inc. 无任何关联或背书关系**；文中提及 Bitwarden 仅用于说明客户端协议兼容性。使用过程中如遇问题，请通过本打包仓库或 Vaultwarden 社区渠道反馈，切勿向 Bitwarden 官方支持渠道提交工单。

## 安装要求与步骤

### 运行前提

- TerraMaster **TOS 7.0 及以上**（支持 `x86_64` 与 `aarch64` 双架构）
- 已从 TOS 应用中心安装并启用 **DockerEngine**

> **非 root 端口说明**：本容器以非 root 用户 `1000:1000` 运行，通过 `ROCKET_PORT=8080` 监听容器内 `8080` 端口（宿主机映射 `18200:8080`），不依赖 `ip_unprivileged_port_start` 等运行时 sysctl 设置，镜像内置 `/healthcheck.sh` 会自动按 `ROCKET_PORT` 探活。

### 安装方式

1. 在 TOS 应用中心搜索 **Vaultwarden（社区打包版）** 点击安装（或通过开发者工具加载对应架构的发布包 `lfy-vaultwarden-x86_64.tar.gz` / `lfy-vaultwarden-aarch64.tar.gz`）。
2. 系统将自动拉取 Docker Hub 官方镜像 `vaultwarden/server:1.38.0`、创建数据目录并将 `./data` 目录权限归属设置为 `1000:1000`，随后启动容器。
3. **升级说明**：当前 TOS 7 平台的 Docker 应用不支持在线原地升级；升级版本时请先卸载旧版本（**切勿勾选“同时删除数据”**），再安装新版本，原有数据目录 `/Volume<N>/DockerAppData/lfy-vaultwarden/data` 将自动保留。

> **发布提示（开发者，遵循 TOS 7 §15.2 规范）**：提交至 TerraMaster 开发者平台时，打包仓库必须为 **GitHub/Gitee 公开仓库**；请将构建产物 `lfy-vaultwarden-x86_64.tar.gz` 与 `lfy-vaultwarden-aarch64.tar.gz` 上传至仓库的 **Releases** 资产中（**切勿将 `.tar.gz` 提交到仓库根目录**），且单一 Release 中勿混放 `.deb` 与 `.tar.gz` 格式，并确保已发布的 Release 资产长期可用。

## 使用说明与安全建议

1. **访问入口**：安装启动后，可点击桌面图标或访问 `http://<您的NAS局域网IP>:18200`（新标签页打开）。
   - 本应用采用端口映射模式与 Vaultwarden 独立账号认证机制，不经过 TOS 网关统一登录；非管理员 TOS 用户需经 NAS 管理员授权后方可在桌面看到应用入口。
2. **HTTPS 反向代理要求与局域网 HTTP 限制（重要）**：
   - 现代浏览器的 **Web Crypto API**（`crypto.subtle`）要求运行在 **HTTPS 安全上下文**（或 `localhost`）中。直接通过局域网明文 HTTP（`http://<您的NAS局域网IP>:18200`）打开浏览器 Web Vault 时，浏览器将拦截加密接口，**无法完成注册、登录与加解密操作**；移动端、桌面端及浏览器扩展客户端在公网或日常同步中也强烈依赖 HTTPS。
   - **强烈建议**：在 TOS 反向代理或独立反代服务（Nginx / Caddy / Traefik 等）上为 `http://<您的NAS局域网IP>:18200` 配置 **HTTPS 反向代理**（启用 WebSocket 转发与 `X-Real-IP` / `X-Forwarded-For` 头），并在容器环境变量中设置 `DOMAIN=https://<您的域名>`。参考上游反代示例：<https://github.com/dani-garcia/vaultwarden/wiki/Proxy-examples>。
3. **注册首个账号后务必关闭公开注册（`SIGNUPS_ALLOWED=false`）**：
   - 上游 Vaultwarden 默认 `SIGNUPS_ALLOWED=true` 以方便初始化注册首个账号。
   - 完成您与家庭成员的初始账号创建后，**请立即在容器环境变量中添加 `SIGNUPS_ALLOWED=false`**（或在启用管理后台后于 `/admin` 关闭允许新用户注册）并重启容器，防止公网或局域网内未经授权的人员注册账号。
4. **管理后台与 `ADMIN_TOKEN` 安全说明**：
   - 为严格遵循安全规范，本应用默认**未硬编码 `ADMIN_TOKEN`** 或任何密码/密钥，管理后台 `/admin` 默认处于禁用状态。
   - 如确需启用管理后台，请勿使用明文口令：请在本地通过 `vaultwarden hash` 或 Argon2id 生成 PHC 哈希后，在 TOS 容器环境变量中手动配置 `ADMIN_TOKEN`（若写入 compose 文件需将 `$` 转义为 `$$`），并确保仅通过受信任网络与 HTTPS 访问 `/admin`。
5. **数据备份**：全部加密数据与密钥持久化保存在 `/Volume<N>/DockerAppData/lfy-vaultwarden/data`。建议定期备份整个目录（或在运行期间通过 `vaultwarden backup` / 向进程发送 `SIGUSR1` 生成一致性 SQLite 快照）。

## 端口说明

| 宿主机端口 | 容器端口 | 协议 | 用途 |
|---|---|---|---|
| `18200` | `8080` | TCP (HTTP) | Vaultwarden Web Vault 与 Bitwarden 兼容 API 入口（公网与浏览器 Web Vault 使用请前置 HTTPS 反向代理） |

## 权限声明（TOS 7 §10.8）

| 权限项 | 说明与用途 |
|---|---|
| 网络：端口 `18200` | 提供 Vaultwarden Web Vault 与 API 服务（桥接网络端口映射 `18200:8080`，未使用 `network_mode: host`） |
| 文件系统：`/Volume<N>/DockerAppData/lfy-vaultwarden/data` | 挂载至容器内 `/data`，持久化保存 SQLite 数据库、JWT RSA 密钥、加密附件、Send 文件与运行时配置 |
| 用户：`lfy-vaultwarden`（TOS 平台用户）/ `1000:1000`（容器内 UID:GID） | 非 root 最小权限运行，未启用 `privileged` 特权模式；TOS 7 安装阶段自动对 `./data` 执行属主授权 |
| 共享文件夹：无（`None`） | Docker 应用不创建也不挂载任何 TNAS 共享文件夹 |

## 运行时文件清单（TOS 7 §12.9.6）

所有运行时持久化与临时文件均严格写入容器内 `/data`（宿主机映射路径 `/Volume<N>/DockerAppData/lfy-vaultwarden/data`），不向宿主机或容器共享 `/tmp`（Vaultwarden 将 Rocket 临时目录定向至 `/data/tmp`）、`/etc`、`/usr` 等系统目录写入文件：

| 路径（相对 `/Volume<N>/DockerAppData/lfy-vaultwarden/data/`） | 用途 | 格式 | 创建时机 | 增长与轮转策略 | 生命周期 |
|---|---|---|---|---|---|
| `db.sqlite3` | Vaultwarden 主数据库（用户、加密密码库条目、组织与元数据，`DATABASE_URL=sqlite:///data/db.sqlite3`） | SQLite3 | 首次启动自动创建 | 随密码库条目与历史记录增长，建议定期备份 | 持久化：重启与重装均保留 |
| `db.sqlite3-wal` / `db.sqlite3-shm` | SQLite WAL 预写日志与共享内存索引（默认 `ENABLE_DB_WAL=true`） | 二进制 | 运行读写期间自动创建 | SQLite 自动 checkpoint 回收 | 临时运行时文件：正常停止时自动合并清理 |
| `rsa_key.pem` | JWT 签名与会话验证用的 RSA 私钥（公钥与 DER 在内存中派生，不单独落盘） | PEM | 首次启动自动生成 | 固定约 2 KB（请妥善保管并纳入备份） | 持久化：重启与重装均保留 |
| `tmp/` | Rocket 上传临时目录（`TMP_FOLDER=/data/tmp`） | 临时二进制文件 | 容器启动时创建 | 仅在上传期间暂存，请求完成后自动删除 | 临时文件：自动清理，不占用系统 `/tmp` |
| `attachments/` | 加密密码库条目附件存储目录（`ATTACHMENTS_FOLDER=/data/attachments`） | 加密二进制文件 | 用户上传附件时按需创建 | 随用户上传增长，可在客户端删除条目附件释放 | 持久化：重启与重装均保留 |
| `sends/` | 加密 Send 临时文件载体目录（`SENDS_FOLDER=/data/sends`） | 加密二进制文件 | 用户创建文件型 Send 时按需创建 | 后台任务每小时（`0 5 * * * *`）自动清理已过期项目 | 持久化至过期或删除后自动清理 |
| `icon_cache/` | 网站 Favicon 图标缓存目录（`ICON_CACHE_FOLDER=/data/icon_cache`） | 图片与缓存元数据 | 加载网站图标时按需创建 | 默认缓存 TTL 30 天（`2592000s`），失败缓存 3 天（`259200s`），后台自动清理过期项 | 可再生缓存：安全删除后可自动重建 |
| `config.json` | 通过 `/admin` 管理后台保存的运行时配置覆盖（`CONFIG_FILE=/data/config.json`） | JSON | 仅在用户主动启用 `ADMIN_TOKEN` 并在 `/admin` 保存配置后创建 | 通常 < 1 MB | 持久化：重启与重装均保留 |
| `db_YYYYMMDD_HHMMSS.sqlite3`（可选） | SQLite 在线一致性快照（`VACUUM INTO`） | SQLite3 | 仅当用户手动执行 `vaultwarden backup` 或发送 `SIGUSR1` 时创建 | 单份大小接近 `db.sqlite3`，由用户自行管理保留份数 | 用户手动管理的备份文件 |
| 容器标准输出日志（Docker 日志驱动托管） | 服务启动、请求与健康检查日志（默认输出至 stdout/stderr，不写容器内文件，除非用户自行设置 `LOG_FILE`） | 结构化文本 | 容器启动后持续输出 | 由 TOS DockerEngine 日志驱动管理，可通过容器管理器或 `docker logs lfy-vaultwarden` 查看 | 随容器生命周期管理 |

## 配置与健康检查

- **环境变量**：默认配置 `TZ=${TZ:-Asia/Shanghai}`（支持时区覆盖）；可按需在 TOS 容器设置中添加 `DOMAIN`、`SIGNUPS_ALLOWED=false`、`ADMIN_TOKEN`（Argon2id 哈希）等上游支持变量。
- **健康检查**：每 `30s` 执行容器内置 `/healthcheck.sh`（`timeout: 10s`、`retries: 3`、`start_period: 15s`），请求 `/alive` 端点同时校验 HTTP 服务与 SQLite 数据库连接健康度（自动兼容自定义端口与子路径）。
- **应用元数据**：通过 `x-app-meta.web` 声明 Web 访问端口 `18200`（`protocol: http`）。

## 本地构建

在 `lfy-vaultwarden/` 目录下执行构建脚本（支持 Linux、macOS 与 Windows Git Bash）：

```bash
cd lfy-vaultwarden
./build.sh
```

脚本将从 `src/` 读取源文件，自动去除 BOM 并将换行符规范化为纯 LF，分别生成 `platform` 为 `x86_64` 与 `aarch64` 的 `config.ini`，打包输出以下两个双架构安装归档（根目录仅包含 `config.ini`、`lfy-vaultwarden.lang`、`lfy-vaultwarden.svg`、`docker-compose.yml` 共 4 个 `0644` 常规文件，并自动完成完整性自检）：

- `dist/lfy-vaultwarden-x86_64.tar.gz`
- `dist/lfy-vaultwarden-aarch64.tar.gz`

## 售后与技术支持

- 打包维护者：`LFY`
- 售后联系邮箱：`2160763843a@gmail.com`
- 打包仓库 Issue：<https://github.com/2160763843a-cpu/lfy-vaultwarden-tos7/issues>
- 上游项目文档（Wiki）：<https://github.com/dani-garcia/vaultwarden/wiki>
- 上游项目仓库：<https://github.com/dani-garcia/vaultwarden>

> 问题反馈提示：与 TOS 7 打包适配相关的问题请提交至上方打包仓库 Issue 或发送邮件至维护者邮箱；与 Vaultwarden 服务端功能本身相关的问题请反馈至上游仓库或 Vaultwarden 社区，**请勿向 Bitwarden 官方支持渠道反馈**。

## 更新日志

### 1.38.0
- 首次发布，适配 TerraMaster TOS 7.0+（`x86_64` / `aarch64` 双架构）
- 原样引用 Docker Hub 官方多架构镜像 `vaultwarden/server:1.38.0`（内置 Web Vault `v2026.11.5`）
- 配置非 root 运行用户（`1000:1000`）、持久化目录挂载 `./data:/data`、`/healthcheck.sh`（`/alive`）健康检查、`x-app-meta` 元数据与完整 26 语言 `lfy-vaultwarden.lang`

## 许可证与合规声明

- **打包文件许可证**：本仓库中的 TOS 7 打包配置、构建脚本、原创图标与说明文档（`src/`、`build.sh`、`README.md`）采用 **MIT License** 发布，详见 [LICENSE](./LICENSE)。
- **上游软件许可证**：上游项目 **Vaultwarden**（<https://github.com/dani-garcia/vaultwarden>）采用 **GNU Affero General Public License v3.0 (AGPL-3.0)** 开源，完整未删节的 GNU AGPL-3.0 许可证全文附于 [LICENSE](./LICENSE)。
- **未修改原样分发声明**：本应用仅通过 `docker-compose.yml` 引用 Docker Hub 官方发布的 `vaultwarden/server:1.38.0` 镜像，未修改或重新编译任何上游 Vaultwarden 代码；对应上游源码可在 <https://github.com/dani-garcia/vaultwarden>（tag `1.38.0`）与 <https://github.com/dani-garcia/bw_web_builds> 获取。
- **非关联与商标声明**：本应用与上游 Vaultwarden 项目均与 Bitwarden 或 Bitwarden, Inc. 无关联。

## Privacy Policy

Privacy policy (data stored on your NAS, retention, user rights, security
measures, third-party sharing, deletion channel):
https://github.com/2160763843a-cpu/lfy-vaultwarden-tos7/blob/main/PRIVACY.md

Third-party API disclosure: No third-party APIs are called by default. Optional SMTP sending, if you configure it, sends mail through the mail server you specify.

## 审核整改说明（清单 TOS-APP-CL-20261231-01）

- C10/C2：源码仓库公开，README 完整；上游 AGPL-3.0 许可证全文见 LICENSE，应用名为 Vaultwarden (Community)，图标自绘，与上游及 Bitwarden 无隶属关系。
- C3/C4/C5/C6：隐私政策见 PRIVACY.md（https://github.com/2160763843a-cpu/lfy-vaultwarden-tos7/blob/main/PRIVACY.md），覆盖保存期、用户权利、安全措施、第三方共享与删除渠道；应用默认不向第三方上传数据，实际行为与声明一致。
- S11：容器以非 root 用户 1000:1000 运行，数据目录 ./data 由 TOS 安装阶段 chown 为该用户，关键文件权限最小化。
- T1（CVE）：2026-12-31 以 Trivy 0.69.3 扫描官方镜像 vaultwarden/server:1.38.0，HIGH 项集中于 Debian 基础层系统库（util-linux、krb5、curl、sqlite3 等），多数暂无上游修复版本，且相关组件（mount、login、Kerberos）在本应用运行路径中不被调用；本包原样引用官方镜像不做修改，将在上游发布修复版本后第一时间升级。部署于局域网、非 root 运行，未修复前请勿直接暴露公网。

### aarch64 审核整改说明（清单 TOS-APP-CL-20270101-01）

2027-01-02 aarch64 版有条件批准上架，整改项 C10/C3/T1 与 x86_64 版相同：C10 源码仓库公开、README 完整；C3 隐私政策见 PRIVACY.md（https://github.com/2160763843a-cpu/lfy-vaultwarden-tos7/blob/main/PRIVACY.md）；T1 见上文 Trivy 0.69.3 扫描结论（官方镜像 vaultwarden/server:1.38.0 多架构同版，HIGH 集中于 Debian 基础层系统库、多数暂无上游修复且运行路径不调用相关组件，本包原样引用官方镜像，上游修复后第一时间升级，局域网非 root 运行、勿直接暴露公网）。下个版本提交时将引用本清单号复核。
