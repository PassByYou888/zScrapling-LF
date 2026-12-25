# zScrapling-LF 构建与运行

## 1. U 盘 zAI_Build 环境（已落地）

- venv：`<zai-root>\envs\scrapling`（Python 3.14.7 + `scrapling[fetchers]==0.5.4`）
- 真实抓取冒烟：`<zai-root>\tests\scrapling_smoke.py` → `SMOKE_OK items=100`（quotes.toscrape.com 10 页）

重建方法：

```powershell
python -m venv <zai-root>\envs\scrapling
<zai-root>\envs\scrapling\Scripts\python.exe -m pip install scrapling[fetchers]==0.5.4
<zai-root>\envs\scrapling\Scripts\python.exe <zai-root>\tests\scrapling_smoke.py
```

## 2. 服务端

```powershell
cd <repo>
python scrapling_lf_service.py
```

`config\service.local.json`（忽略提交）：

```json
{ "python_candidates": ["<zai-root>/envs/scrapling/Scripts/python.exe"] }
```

冒烟：

```powershell
python tests\lf_client_smoke.py ipc:scrapling
python tests\lf_client_smoke.py ipc:scrapling --shutdown-server
```

## 3. Pascal 库与 Demo

- 库源码：`<repo>\clients\pascal\`（镜像 `E 盘 zScrapling-LF\clients\pascal\`）
- Q 盘 Demo：`<demo-dir>\`
- Z 核心单元：仓库内置完整 Z 系拷贝 `demos\pascal\zcore`，各 `.lpi` 的单元搜索路径直接指向 `..\zcore`，无需任何外部盘符路径。
- 编译：

```powershell
lazbuild <demo-dir>\_1508_zScrapling_CLI\zScrapling_CLI.lpi
lazbuild <demo-dir>\_1509_zScrapling_Studio\zScrapling_Studio.lpi
```

- 运行：

```powershell
<demo-dir>\Binary\_1508_zScrapling_CLI_run.exe --mode=extract --url=https://quotes.toscrape.com/ --max-pages=2
<demo-dir>\Binary\_1509_zScrapling_Studio.exe --auto --mode=extract --pages=2 --shot=<demo-dir>\screenshots\1509_zScrapling_Studio_extract.png
```

## 4. 已知环境注意

- 本机发布工作盘为 R 盘，Q 盘放 Demo，E 盘放 Pascal 库正式副本，U 盘为 zAI_Build 构建盘，Z 核心来自知识库/核心库所在网络视图。
- 运行 GUI Demo 时，某些 shell 会等待 GUI 子进程退出而表现为「挂起」；自动化时用后台任务启动并轮询日志/截图。从 SMB 路径首次直接启动新编译的 Studio exe 若被系统安全提示拦截，可先把 `Binary\` 复制到本地盘运行。
- 不要用 `Halt()` 在 `try/finally` 中退出 LingoFuse 客户端；正常释放 Facade 后自然退出。