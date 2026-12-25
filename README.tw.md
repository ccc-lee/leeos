# leeos

[English](README.md) | 繁體中文

用 [Lee](https://github.com/ccc2027/lee) 寫成、並在 Lee 裡證明正確的作業系統，目標平台是 RISC-V 64（QEMU `virt`）。

## 內容

- **Lee 寫的核心**，跑在監督者模式（S 模式）。所有決策（頁表、頁框、排程、系統呼叫、行程、檔案系統）都是
  Lee 程式。其他程式碼只在 `runtime/`：一小段機器模式的開機碼、一個以組合語言寫的 context 切換原語，以及幾個
  C 輔助函式。
- Sv39 位址空間、計時器搶占、`spawn`／`wait`／`exit`、`sbrk`、在 page fault 時長大的堆疊、ELF 載入器、virtio
  區塊裝置驅動與簡單的檔案系統。
- **Lee 寫的使用者程式**（`user/`），shell 也是其中之一：它們跑在使用者模式，各有自己的位址空間。
- **證明**：抽象規格與它的隔離定理 ⓪（`src/Leeos/Spec.lee`），以及連到規格的 Sv32 隔離（`src/Leeos/Refine.lee`）。
  路線圖（[doc/roadmap.md](doc/roadmap.md)）規劃了精化定理 ① 與端到端定理。

## 執行

需要 `lee`（1.4.2 以上）、`riscv64-unknown-elf-gcc`、`qemu-system-riscv64` 與 `xxd`。

```sh
tools/image.sh      # 建出核心（build/leeos）與磁碟（build/disk.img）
tools/run.sh        # 在 QEMU 上開機，主控台就是這個終端機
```

shell 的指令：

| 指令 | 作用 |
|---|---|
| `ls` | 列出磁碟上的檔案 |
| `cat 檔案…` | 印出檔案內容 |
| `hello` | 執行 Lee 寫的使用者程式 |
| `help` | 內建指令說明 |
| `halt` | 關機（或按 Ctrl-A 再按 X） |

其他指令會從磁碟執行同名的程式，這一行的字當作它的參數。要加程式，在 `user/` 放一個 `foo.lee`（要有
`def main : IO Unit`），再跑一次 `tools/image.sh`。

## 測試

```sh
./test.sh           # lee test（證明、主機上的測試），再把 qemu/*.lee 逐一在 QEMU 上開機比對
./test.sh --quick   # 只跑 lee test
```

`LEE` 指定 lee 執行檔（預設是 PATH 上的 `lee`）。
