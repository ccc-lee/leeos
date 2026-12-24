# 對 Lee 的需求

leeos 開發中遇到、需要 Lee（語言、編譯器、工具鏈、標準函式庫）提供或修正的事項。leeos 不修改 Lee 的
repository，目前以 workaround 處理，Lee 改好後再移除。多數屬於 Lee roadmap1.x 的 v1.6（系統程式）。

| # | 需求 | 目前的 workaround |
|---|---|---|
| 1 | `lee build --target riscv64-virt` 能換掉 `runtime/virt`（連結腳本、開機碼、trap 入口、`sys.c`），例如 `--runtime DIR` 或 `lee.toml` 的設定；leeos 的核心跑在 S 模式，需要自己的 M 模式韌體與記憶體配置 | `tools/cc.sh` 當 `LEE_TARGET_CC`，把指令列上 `runtime/virt/*` 的路徑換成 leeos 的 `runtime/*` |
| 2 | 錯誤位置：`s!"{t.toNat > 0}"`（`ToString Prop`）報在檔案的 1:1，而不是插值所在的行 | 無（自己找） |
| 3 | `lee.toml` 能列 `--ffi` 的 C 檔與目標（`target = "riscv64-virt"`），讓 `lee build` 不必包一層腳本 | `tools/build.sh` |
