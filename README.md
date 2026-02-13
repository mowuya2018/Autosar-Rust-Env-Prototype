# Env_Prototype: C/Rust 混合编译验证原型

本工程是 **公众号：莫无涯的Blog** 技术文章《实战篇01：在 Docker 中构建 C/Rust 混合编译流水线》的配套代码，旨在演示如何在不破坏现有 C 项目构建体系的前提下，引入 Rust 静态库并进行交叉编译。

## 1. 快速开始 (面向 Windows 用户)

如果你是一台新电脑，没有安装 Rust 环境或 ARM GCC，只需以下两步即可完成构建：

### 前置条件

1. **安装 Docker Desktop**：[前往官网下载](https://www.docker.com/products/docker-desktop/)。
   * 安装后请确保启动成功。
   * **国内加速提示**：建议在 Docker Desktop 设置中配置 Registry Mirrors（如阿里云或 Docker Proxy），否则下载基础镜像可能较慢。

### 构建步骤

1. **构建工具链镜像** (只需一次)：
   打开 PowerShell，进入本目录运行：
   ```powershell
   docker build -t rust-env-proto-hybrid-linked .
   ```
2. **执行编译**：
   直接运行提供的自动化脚本：
   ```powershell
   .\dev.ps1
   ```

   编译成功后，你会在当前目录下看到 `hybrid_binary.elf`。

---

## 2. 核心架构：两种使用姿势

本工程展示了 Docker 在嵌入式开发中的“双重身份”：

### A. 本地开发模式 (Local Development)

* **工具**：使用 `.\dev.ps1` 脚本。
* **原理**：通过 Docker 的 **Volume Mount (-v)** 机制，将你 Windows 上的代码目录挂载到容器内。
* **优势**：
  * **极致速度**：编译产物存放在宿主机的 `target/` 目录，支持 Cargo 的**增量编译**。改动一行代码，秒级出结果。
  * **丝滑体验**：你可以继续使用 Windows 上的 VS Code 编写代码，容器只负责“翻译”（编译）。

### B. CI/CD 集成模式 (Continuous Integration)

* **工具**：直接执行 `docker build`。
* **原理**：Dockerfile 中的 `COPY src ./src` 会将代码完整复制进镜像内部进行构建。
* **优势**：
  * **绝对一致性**：生成的镜像包含从源码到二进制的全过程。在 CI 服务器（如 GitHub Actions/GitLab CI）上，它能确保环境与开发机 100% 一致。
  * **不可变性**：一旦构建完成，这个镜像就是该版本代码的“时间胶囊”。

---

## 3. 常见问题 (FAQ)

* **为什么不需要安装 Rust？**
  所有的工具（Rustc, Cargo, arm-none-eabi-gcc）都已封装在 Docker 镜像中。
* **构建时报错连接超时？**
  本工程已默认配置清华大学 TUNA 镜像源（针对 Debian APT 和 Cargo）。如果依然超时，请检查你的网络代理设置。
*   **生成的 ELF 可以在硬件上跑吗？**
    本原型主要验证**符号链接**和**混合编译流水线**。由于缺少中断向量表（Startup Code），该 ELF 仅供静态分析（如使用 `nm` 或 `objdump` 查看符号），不可直接烧录。
*   **支持商业编译器（IAR / HighTec / Tasking）吗？**
    完全支持。本 Demo 使用 GCC 是为了开源易用性。在生产环境中，你可以在 Docker 中产出 Rust 静态库 (`.a`)，然后将其手动添加进 IAR 或 HighTec 的工程中进行链接，该“木马”策略依然有效。

---

## 4. 目录结构

* `src/main.c`: C 语言入口。
* `src/lib.rs`: Rust 业务逻辑（通过 `no_mangle` 导出接口）。
* `memory.x`: 链接脚本，定义 Cortex-M3 内存布局。
* `Dockerfile`: 环境定义。
* `dev.ps1`: 开发环境入口脚本。

---

## 更多探索

如果你对 **Rust 嵌入式、AUTOSAR 架构重构**感兴趣，欢迎关注我的公众号：

👉 **莫无涯的Blog**

我们会持续分享从“环境搭建”到“形式化验证”的全链路实战经验。
