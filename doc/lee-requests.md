# 對 Lee 的需求

leeos 開發中遇到、需要 Lee（語言、編譯器、工具鏈、標準函式庫）提供或修正的事項。leeos 不修改 Lee 的
repository，目前以 workaround 處理，Lee 改好後再移除。多數屬於 Lee roadmap1.x 的 v1.6（系統程式）。

| # | 需求 | 目前的 workaround |
|---|---|---|
| 1 | `lee build --target riscv64-virt` 能換掉 `runtime/virt`（連結腳本、開機碼、trap 入口、`sys.c`），例如 `--runtime DIR` 或 `lee.toml` 的設定；leeos 的核心跑在 S 模式，需要自己的 M 模式韌體與記憶體配置 | `tools/cc.sh` 當 `LEE_TARGET_CC`，把指令列上 `runtime/virt/*` 的路徑換成 leeos 的 `runtime/*` |
| 2 | 錯誤位置：`s!"{t.toNat > 0}"`（`ToString Prop`）報在檔案的 1:1，而不是插值所在的行 | 無（自己找） |
| 3 | `lee.toml` 能列 `--ffi` 的 C 檔與目標（`target = "riscv64-virt"`），讓 `lee build` 不必包一層腳本 | `tools/build.sh` |
| 4 | ✅ Lee v2.48 已解決：`do` 的 `for` 迴圈內 `return none`（`Option` 結果）推不出型別：`Option (?m …)` 對不上 `?m` | 改寫成遞迴函式（2.44 的修正在 2.47 撤回，2.48 重新修好；leeos 的程式碼還沒改回）|
| 5 | ✅ Lee v2.44（`while`、`repeat`） 已解決：`do` 區塊沒有 `while` | 以 fuel 參數的遞迴函式代替（leeos 的程式碼還沒改回）|
| 6 | ✅ Lee v2.44 已解決：`if c then pure none else` 換行後接 `match` 會報 `expected a statement after do` | 把後半段抽成獨立函式（leeos 的程式碼還沒改回）|
| 7 | 使用者程式的 runtime：`lee build` 能為非 `virt` 的裸機環境（例如 leeos 的使用者模式，只有 `ecall`）連結，不必借用 `--target riscv64-virt` 再換掉它的 runtime | `tools/ucc.sh` 換掉 `runtime/virt` 為 `user/runtime` |
| 8 | ✅ Lee 已支援（只在 `do` 區塊裡，同 Lean） 已解決：`s!"… {← e} …"`：插值裡不能用 `←`（Lean 可以） | 先 `let x ← e`（leeos 的程式碼還沒改回）|
| 9 | ✅ Lee v2.49 已解決（`Raw.load16`／`store16`／`load32`／`store32`）：`Std.Raw` 加上 16 與 32 位元的 volatile 存取（virtio-mmio 的暫存器必須 32 位元存取，ring 有 16 位元欄位） | 不再需要：`Virtio.lee` 直接用 `Raw`，`runtime/sys.c` 的 `leeos_load32` 等已移除 |
| 10 | ✅ Lee v2.44（也有 `let pat := e | alt`） 已解決：`let some x ← e \| alt`（Lean 的模式 `let`） | `need : Option α → String → IO α`（leeos 的程式碼還沒改回）|
| 11 | ✅ Lee v2.44（`IO.exit n : IO α`） 已解決：`IO.exit` 的型別是 `IO Unit`，不能用在要 `IO α` 的地方（Lean 是 `IO α`） | 後面接 `pure default`，需要 `Inhabited`（leeos 的程式碼還沒改回）|
| 12 | ✅ Lee v2.44（`IO.FS.readBinFile`／`writeBinFile`，`Array UInt8`） 已解決：二進位檔案的讀寫（`IO.FS.readBinFile`／`writeBinFile` 與 `ByteArray`）：`readFile` 只收 UTF-8，`mkfs` 讀不了 ELF | `mkfs` 經 `od` 讀位元組、輸出十六進位再以 `xxd -r -p` 轉成映像檔（leeos 的程式碼還沒改回）|
| 13 | 裸機 runtime（`LEE_NO_THREADS`）一律定義 `LEE_NO_FS`，`IO.FS.readFile` 等回 "no file system"；希望有選項讓它們照常經過 newlib（`fopen`／`_open`…），作業系統提供系統呼叫即可 | `Leeos.User.readFile`（C 輔助函式直接做 leeos 的系統呼叫）。Lee v2.49 的 `-DLEE_STDIO_FILES` 讓 `IO.FS.*` 走 stdio，但 riscv64-virt 的 freestanding `libc.c` 的 `fopen` 一律回 `ENOENT`、`fread`／`fwrite` 只認 fd 0–2，所以在 leeos 上還沒效果；希望 `fopen`／`fread`／`fwrite`／`fseek`／`fclose` 經過 `sys.c` 的 `_open`／`_read`／`_write`／`_lseek`／`_close` 掛勾 |
| 14 | ✅ Lee 已解決（v2.49 確認）：`s!"…"` 插值裡不能有字串字面值（`{f "x"}` 報 unterminated `{`） | 先 `let`（leeos 的程式碼還沒改回）|
| 15 | ✅ Lee v2.44 已解決：`for x in ← e do` 要寫成 `for x in (← e) do` | 加括號（leeos 的程式碼還沒改回）|
| 16 | **裸機上的尾呼叫**：`--target riscv64-virt`（沒有 `-flto`，加了也一樣）時，`IO` 裡尾端位置的遞迴（`partial def loop … := do … loop k'`、互遞迴）與 `for` 迴圈每一圈都吃堆疊（約 300 位元組；核心的 trap 迴圈約 4 KiB），長時間執行的程式（核心、等輸入的 shell）會把堆疊用完；希望後端把自我尾呼叫編成迴圈，或 `for` 不吃堆疊。✅ **v1.4.2 解決**（v1.4.1 修好尾遞迴與 `for`，v1.4.2 修好 bind 之後的 `else if`）：舊的遞迴 trap 迴圈在 1.4.2 通過 200 000 次 trap 測試。leeos 現在要求 lee ≥ 1.4.2（`test.sh` 會檢查） | 不再需要：核心的 trap 迴圈又是單純的遞迴（`qemu/traps.lee` 跑 20 萬次 trap 檢查堆疊不長）；測試用的大量 yield 寫在 C |
| 17 | ✅ Lee v2.19 已解決（libc 經 `sys.c` 的 `_read` 讀輸入）：**v2.18 freestanding libc 沒有輸入**：`runtime/virt/libc.c` 的 `getchar`／`fgetc`／`fread` 一律回傳 EOF，`IO.getLine` 因此讀不到東西；希望輸入跟輸出一樣經過 `sys.c` 的掛勾（例如 `int _read(int fd, char *buf, int n)`，預設回傳 0），作業系統的使用者 runtime 就能自己提供 | 不再需要：使用者 runtime 的 `_read` 走 leeos 的 `read` 系統呼叫；核心的 `_read` 回傳 0 |
