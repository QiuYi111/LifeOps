# 🤖 LifeOps: Serverless AI Schedule Agent

<div align="center">

![Status](https://img.shields.io/badge/Status-Active-success)
![Platform](https://img.shields.io/badge/Platform-GitHub%20Actions-2088FF?logo=github-actions&logoColor=white)
![Agent](https://img.shields.io/badge/Agent-Claude%20Code-D97757)
![Interface](https://img.shields.io/badge/Interface-Feishu%20%2F%20Lark-00D6B9)
![License](https://img.shields.io/badge/License-MIT-blue)

**"My calendar lives in Git, managed by Claude, notified via Feishu."**

[功能特性] • [架构设计] • [快速部署] • [配置指南]

</div>

---

## 📖 简介 (Introduction)

**LifeOps** 是一个基于 **GitOps** 理念的无头（Headless）个人日程管理系统。

在这个系统中，**Git 仓库是唯一的真理来源 (Single Source of Truth)**。所有的日程数据都以 JSON 格式存储在私有仓库中。你不需要打开复杂的日历应用，只需要在 **飞书 (Feishu/Lark)** 中与 AI 机器人对话，它就会利用 **GitHub Actions** 的边缘计算能力，驱动 **Claude 3.5 Sonnet** 进行智能决策、冲突检测和日程排期。

### ✨ 核心特性

- **🗣️ 自然语言交互**：直接对机器人说 *"明早 9 点有深度工作，别让人打扰"*，自动识别时间与意图。
- **🧠 智能冲突仲裁**：内置 XML "宪法"，自动保护 **P0 (生存)** 和 **P1 (深度工作)** 任务，拒绝低优先级打扰。
- **🎨 交互式卡片**：查询日程时，返回精美的飞书富文本卡片，支持类似表格的多列布局。
- **⚡️ 读写分离架构**：Sealos 网关拦截查询请求（秒级响应），GitHub Actions 处理修改请求（智能决策）。
- **⏰ 主动式关怀**：根据早/中/晚不同时段，主动发送元气满满的日程简报。
- **🔒 数据完全私有**：数据在你自己手里（Private Repo），不经过任何第三方 SaaS 数据库。

---

## 🏗️ 系统架构 (Architecture)

```mermaid
graph LR
    User["👤 User (Feishu)"] -->|Chat| Gateway["⚡ Sealos/Laf"]
    Gateway -->|Query Intent| Raw["📄 GitHub Raw JSON"]
    Gateway -->|Modify Intent| Action["🐙 GitHub Actions"]
    Action -->|Think| Claude["🧠 Claude Code"]
    Claude -->|Modify| Git["📝 schedule.json"]
    Action -->|Notify| Bot["🤖 Feishu Bot"]
    Bot -->|Card Msg| User
    Raw -.->|Fast Response| Gateway
```

---

## 📸 效果展示 (Screenshots)

![showcase](./assets/showcase.jpg)

## 🚀 快速部署 (Quick Start)

### 前置准备

* 一个 **GitHub** 账号
* 一个 **飞书 (Lark)** 企业自建应用（机器人）
* 一个 **Sealos (或者 Laf)** 账号（用于网关转发）
* **Claude** 或 **Zhipu (智谱)** API Key

### 步骤 1: 使用模版创建仓库

点击本项目右上角的 **"Use this template"** 按钮，创建一个新的 **Private (私有)** 仓库。

> ⚠️ **警告**：请务必设为私有，因为 `schedule.json` 将包含您的私人日程。

### 步骤 2: 配置飞书机器人

1. 前往 [飞书开放平台](https://open.feishu.cn/) 创建企业自建应用。
2. **添加能力**：开启“机器人”。
3. **权限管理**：开通 `im:messages` (接收消息) 和 `im:messages:read` (读取消息)。
4. **发布版本**：创建版本并发布（这一步必须做，否则发不出消息）。
5. 记录 `App ID` 和 `App Secret`。

### 步骤 3: 部署 Sealos 网关

1. 登录 [Sealos](https://cloud.sealos.io/) 或 [Laf](https://laf.run/)。
2. 新建一个云函数 `feishu-bridge`。
3. 将本项目 `gateway/feishu-bridge.js` (需自行提取或参考文档) 的代码复制进去。
4. 在 Sealos 环境变量中配置：
   * `FEISHU_APP_ID` / `FEISHU_APP_SECRET`
   * `FEISHU_ENCRYPT_KEY` (如果在飞书开启了加密)
   * `GITHUB_TOKEN` (需生成的 PAT，权限勾选 `repo`)
   * `GITHUB_REPO` (格式: `YourName/RepoName`)
5. 发布函数，获取 **URL**。
6. 回到飞书开放平台 -> **事件订阅**，填入该 URL，并添加 `接收消息` 事件。

### 步骤 3 (进阶): 自托管部署 (1Panel + Docker)

如果您希望完全私有化受控，不依赖第三方云平台（如 Sealos/Laf），可以使用 Docker 在自己的服务器上部署。本项目针对 **1Panel** 面板进行了优化，具有资源占用极低（约 30MB 内存）且响应极快的优点。

#### 1. 准备工作目录
您可以直接使用本项目 [gateway/](./gateway) 目录下准备好的核心文件：
- [index.js](./gateway/index.js): 转发逻辑源码。
- [Dockerfile](./gateway/Dockerfile): 镜像构建配置文件。
- [docker-compose.yml](./gateway/docker-compose.yml): 容器编排文件。

#### 2. 配置环境变量
在 `docker-compose.yml` 中配置以下关键凭据：
- `FEISHU_ENCRYPT_KEY`: 飞书后台设置的解密密钥。
- `GITHUB_REPO`: 目标仓库（格式：`owner/repo`）。
- `GITHUB_TOKEN`: 具有 `repo` 权限的 GitHub Personal Access Token。

#### 3. 1Panel 一键启动
1. 登录 **1Panel** 面板，进入 **容器 -> 编排**。
2. 点击 **创建编排**，选择刚才创建的目录。
3. 在 **网站 -> 反向代理** 中新建一个反代网站（建议开启 HTTPS），代理目标地址设置为：`http://127.0.0.1:9999`。

> [!CAUTION]
> **安全提示**：请勿将包含真实 Token 的配置文件上传至任何公开仓库。


### 步骤 4: 配置 GitHub Secrets

在您的 GitHub 仓库 -> Settings -> Secrets and variables -> Actions 中添加：

| Secret Name           | 说明                                    |
| :-------------------- | :-------------------------------------- |
| `ZHIPU_API_KEY`     | 用于驱动 Claude Code (通过智谱兼容层)   |
| `FEISHU_APP_ID`     | 飞书应用 ID                             |
| `FEISHU_APP_SECRET` | 飞书应用 Secret                         |
| `FEISHU_USER_ID`    | 您的飞书 Open ID (用于定时任务主动推送) |

---

## ⚙️ 配置指南 (Configuration)

### 🧠 调整 AI 大脑 (`config/instructions.xml`)

这是 Claude 的“宪法”。您可以在这里定义：

* **优先级矩阵**：什么任务是 P0（不可撼动），什么是 P3（随时可删）。
* **作息习惯**：比如 "Morning Block" 是 9:00-11:00，禁止安排会议。

### 🤖 调整机器人视觉 (`scripts/feishu_bot.py`)

如果您想修改卡片的配色或布局，可以修改此 Python 脚本中的 `render_schema_v2_card` 函数。

---

## 🗣️ 使用示例 (Usage)

### 1\. 查询模式 (Sealos 极速响应)

> "看看明天的日程"
> "今天有什么安排？"

### 2\. 修改模式 (Claude 智能决策)

> "明天上午 10 点加个产品周会"
> "把下午的 P3 任务都删掉，我要睡觉"
> "把周会推迟到下午 4 点"

---

## 📄 License

Distributed under the MIT License. See `LICENSE` for more information.

---

*Built with ❤️ by [Your Name] using Claude Code & GitHub Actions.*
