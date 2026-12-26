# leeos 路線圖

leeos 是用 Lee 寫成、並在 Lee 裡證明正確的作業系統，目標平台是 RISC-V 64（QEMU `virt`）。
2026-12-25 起，作業系統的工作從 Lee 移到這裡（就像硬體交給 leeda）：Lee 只提供語言、工具鏈、
穩定的 `Models.RiscV`／`Models.Rv64`／`Models.Platform`，以及編譯器的定理 ②④；leeos 負責核心、
定理 ⓪①、inline assembly 的合約與端到端定理。

來源：Lee 的 `doc/roadmap1.x.md`（「作業系統交給 leeos」）、`doc/roadmap.md` §6、§8.1–§8.3、M10、Capstone。

本規劃隨時可以修改：做的過程中發現順序不對、某一項太大或不值得，就直接改這份文件（在[修改紀錄](#修改紀錄)記一行）。

## 目標

1. **Lee 寫的核心**：行程的建立、等待、結束與記憶體配置由 Lee 決定；RV64 + Sv39，排程器切換 `satp`；
   virtio 區塊裝置；簡單的檔案系統；shell（讀一行、執行使用者程式、`ls`、`cat`）。
   **驗收**：在 QEMU 上開機進入 shell，執行用 Lee 寫的使用者程式。
2. **驗證作業系統**：定理 ⓪（抽象規格 `Leeos.Spec` 滿足隔離與不干擾）與定理 ①（實作精化規格：頁表
   `map`／`unmap`、trap 進出時暫存器的保存與恢復、系統呼叫、`satp` 切換對應規格的 `switch`）；
   inline assembly 的合約以 ISA 規格（`Models.Rv64`）證明。
   **驗收**（Lee roadmap §8.5）：`lee-check` 從空快取重新檢查；`lee-check --show` 列出的公理只有明列的假設；
   沒有 hole、沒有 `sorry`。
3. **端到端定理**：把 ①、Lee 的編譯器定理 ②、leeda 的 CPU 定理 ③ 接成
   $\mathit{cpu}(\mathrm{compile}(\mathit{os})) \models \Phi$，並在 leeda 的 FPGA CPU 上執行 leeos。

## 架構

```
leeos/
├── src/Leeos/Spec.lee      抽象規格（狀態機）與定理 ⓪（從 Lee 的 lib/Os/Spec.lee 搬來）
├── src/Leeos/Refine.lee    Sv32 頁框隔離連到規格（從 Lee 的 lib/Os/Refine.lee 搬來）
├── src/Leeos/Sched.lee     排程策略（輪轉）與證明
├── src/Leeos/Syscall.lee   系統呼叫的決策與編碼
├── src/Leeos/Vm.lee        頁框配置與 Sv39 頁表（純函式，以 `Models.Rv64.translate` 檢查）
├── src/Leeos/Elf.lee       ELF 解析；Fs.lee 檔案系統格式；Abi.lee 系統呼叫編號；Virtio.lee 區塊裝置驅動
├── src/Leeos/Kernel.lee    核心的 `IO` 殼：記憶體、行程、trap 迴圈、系統呼叫
├── src/Leeos/Machine.lee   核心需要的機器操作（`@[extern_c]`，C 與組合語言）
├── src/Leeos/User.lee      使用者程式用的系統呼叫
├── kernel/Main.lee         核心（`Leeos.Kernel.main "sh"`；lee build --target riscv64-virt，經 tools/cc.sh 換成 leeos 的 runtime）
├── runtime/                核心的機制：M 模式開機韌體、S 模式 trap 入口與 context 切換（組合語言）、Lee C 函式庫要的系統呼叫
├── user/                   使用者程式（Lee）與使用者 runtime（以 ecall 實作 Lee C 函式庫要的系統呼叫）
├── tools/                  建置腳本、mkfs（Lee 寫的主機程式）
├── tests/                  lee test 的測試（accept：證明；run：主機上執行的純函式測試）
├── qemu/                   在 QEMU 上開機、比對輸出的測試
└── test.sh                 全部測試
```

設計原則：

- **核心跑在 S 模式**，與 `Models.Rv64.Machine`（S／U 模式、`satp`、`stvec`、`stimecmp`）一致，定理 ① 才能直接用
  Lee 的 ISA 模型。M 模式只是 `runtime/firmware.S` 這段開機碼：設定 PMP、把例外與中斷委派給 S 模式、開啟 Sstc，
  然後 `mret` 進入 S 模式的核心。
- **核心是一個 Lee 迴圈**：`kloop : KState → IO Unit`。機制只有一個以組合語言寫的原語 `run(ctx)`：載入行程的
  暫存器與 `satp`，`sret` 進入使用者模式，直到 trap 才回到 Lee，傳回 `scause`／`stval`。所以 Lee 的 runtime
  永遠不會在執行中被中斷重入，所有決策（排程、系統呼叫、頁表、配置）都是 Lee 的純函式，可以證明。
- **位址空間**：每個使用者頁表都以超級頁對映核心（0x80000000 起 1 GiB，無 U 位元）與裝置（0 起 1 GiB，無 U），
  trap 進入時不必換頁表；使用者空間在 0x40000000–0x7FFFFFFF。
- **純函式 + 薄殼**：頁表、行程表、檔案系統的邏輯寫成對抽象記憶體的純函式並證明；`IO` 殼只把它們的結果寫進
  實體記憶體（`Std.Raw`）。

## 版本

版本號只表示順序。✅ 完成、🚧 進行中、⬜ 未開始。

### 核心

| 版本 | 內容 | 狀態 |
|---|---|---|
| v0.1 | 專案骨架：`lee.toml`、`test.sh`、AGENTS.md、本文件、`doc/lee-requests.md`；`Os.Spec`／`Refine`／`Sched`／`Syscall` 搬進 `Leeos.*`，證明通過 | ✅ |
| v0.2 | 開機：leeos 自己的 runtime（M 模式韌體 → S 模式、newlib 系統呼叫、連結腳本），`tools/cc.sh` 取代 Lee 的 `runtime/virt`；Lee 寫的核心在 S 模式印出開機訊息並關機；`qemu/` 比對輸出 | ✅ |
| v0.3 | 頁框與頁表：Lee 的頁框配置器、Sv39 頁表（`map`、`lookup`）的純函式模型與寫進記憶體的殼；主機測試 | ✅ |
| v0.4 | 使用者模式：context 切換原語 `run(ctx)`（組合語言）、S 模式 trap 入口；以 Sv39 執行使用者程式、系統呼叫（輸出、結束）、計時器搶占、兩個行程輪流、排程在 Lee | ✅ |
| v0.5 | Lee 寫的使用者程式：使用者 runtime（以 `ecall` 實作 newlib 的 `_write`／`_sbrk`／`_exit`），連結在 0x40000000；核心以 Lee 解析 ELF 並對映；`sbrk` 由 Lee 配置頁框 | ✅ |
| v0.6 | 行程：`spawn`／`wait`／`exit`／`getpid` 由 Lee 決定，行程表、父子關係、回收頁框 | ✅ |
| v0.7 | virtio 區塊裝置（virtio-mmio，輪詢），Lee 寫的驅動 | ✅ |
| v0.8 | 檔案系統：`Leeos.Fs`（格式的純函式，`mkfs` 與核心共用）、Lee 寫的 `tools/Mkfs.lee`（主機程式）、核心掛載 virtio 磁碟；`open`／`read`／`close`／`fsize`／`dirent` 系統呼叫；程式從磁碟載入，`argc`／`argv` 由核心放在使用者堆疊 | ✅ |
| v0.9 | shell（`user/sh.lee`，使用者模式的 Lee 程式）：從主控台讀一行（核心的 `read` 系統呼叫、回顯）、內建 `ls`／`cat`／`help`／`exit`／`halt`，其他指令從磁碟執行並等待；`kernel/Main.lee` 開機進入 shell，`tools/image.sh`、`tools/run.sh`。**核心的驗收**（`qemu/shell.lee`） | ✅ |
| v0.10 | 檔案寫入（`create`／`write` 系統呼叫、目錄更新寫回磁碟）、`echo TEXT > FILE`；Lee runtime 的 `IO.FS` 經 newlib 走 leeos 的系統呼叫（等 lee-requests #13） | ⬜ |

### 驗證

| 版本 | 內容 | 狀態 |
|---|---|---|
| v0.11 | 規格擴充：`Leeos.Spec` 加上系統呼叫（`write`、`sbrk`、`spawn`、`wait`、`exit`），⓪ 隨之延伸 | ⬜ |
| v0.12 | 頁表的合約：`map`／`unmap` 對 `Rv64.translate` 的定理（只改動該頁的轉換） | ⬜ |
| v0.13 | 行程隔離：核心建立的頁表滿足 `Rv64.run_isolated` 的 `SafeWrites`（Lee roadmap M10 的「具體核心滿足 `Good`」） | ⬜ |
| v0.14 | trap 進出：`run(ctx)` 與 trap 入口的組合語言寫成 `Rv64` 指令字，以 ISA 模型證明暫存器的保存與恢復、`satp` 切換 | ⬜ |
| v0.15 | 精化 ①：核心的純函式步驟（`KState` 的轉移）精化 `Leeos.Spec`（`Std.Refine` 的模擬關係） | ⬜ |
| v0.16 | §8.5 驗收：`lee-check --show` 只列明列的假設（C runtime、newlib、組譯器、編譯器 ②） | ⬜ |

### 端到端

| 版本 | 內容 | 狀態 |
|---|---|---|
| v1.0 | 端到端定理：① + ②（Lee）+ ③（leeda）以 `Std.Refine` 的組合定理接起來 | ⬜ |
| v1.1 | 在 leeda 的 FPGA CPU 上開機（需要 leeda 的 RV64、Sv39、S 模式） | ⬜ |

## 對 Lee 的需求

見 [lee-requests.md](lee-requests.md)。leeos 不修改 Lee 的 repository；需要 Lee 改的地方記在那裡，先以 workaround 處理。

## 修改紀錄

| 日期 | 改動 |
|---|---|
| 2026-12-25 | 初版：作業系統從 Lee 移到 leeos（Lee roadmap1.x 的「作業系統交給 leeos」），核心 v0.1–v0.10、驗證 v0.11–v0.16、端到端 v1.0–v1.1 |
