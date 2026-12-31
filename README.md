# RISC-V SoC

這是一個以純 Verilog-2001 撰寫的精簡型、可直接模擬的 RISC-V 系統單晶片（SoC）。
架構包含 5 階管線化（5-stage pipelined）RV32I CPU 核心、BTB + 2-bit 分支預測器（Branch Predictor）、AMBA APB 匯流排子系統，以及採記憶體映射（memory-mapped）的 GPIO 與 Timer 周邊模組（已完成 Vivado `xsim` 與 Icarus Verilog 模擬驗證）。

---

## Features

### CPU Core (`rtl/core/`)
- **ISA**：RV32I（完整支援算術/邏輯/移位、`LUI`/`AUIPC`、`JAL`/`JALR`、`BEQ`/`BNE`/`BLT`/`BGE`/`BLTU`/`BGEU`、Byte/Halfword/Word Load/Store）
- **Pipeline**：獨立拆分的 5-stage 管線（`if_stage`、`id_stage`、`ex_stage`、`mem_stage`、`wb_stage`）搭配集中管理的 `pipeline_regs`
- **Hazard Handling**：EX→EX / MEM→EX Data Forwarding（含 `JAL`/`JALR` 的 `PC+4` 旁路）、WB→ID RegFile 旁路與 Load-Use Stall
- **Branch Prediction**：64-entry BTB + 2-bit Saturating Counter（詳細設計請見 [branch_predictor_readme.md](doc/branch_predictor_readme.md)）
  - `JALR` 觸發 redirect/flush 但不寫入 BTB
  - `apb_stall` 期間自動遮罩 `ex_update_en`，避免重複更新 PHT

### Bus & Memory (`rtl/bus/`, `rtl/memory/`)
- **Local IMEM / DMEM**：指令 ROM 與資料 RAM 直接連接 CPU 本地 IF/MEM 介面，單週期存取（不經 APB）
- **AMBA APB Bridge (`apb_bridge.v`)**：標準 `IDLE → SETUP → ACCESS` 狀態機，支援 `PREADY == 0` wait-state 並產生 `apb_stall` 凍結整條管線
- **APB Interconnect (`apb_interconnect.v`)**：依位址解碼產生 `PSEL0`/`PSEL1`；存取未映射位址回傳 `PSLVERR = 1` 與 `PREADY = 1`

### Peripherals (`rtl/peripherals/`)
- **GPIO (`gpio_ctrl.v` + `apb_gpio_wrapper.v`)**：32-bit 方向控制、輸出入暫存器、`SET`/`CLR` 原子操作、輸入端 2-FF 同步
- **Timer (`timer_ctrl.v` + `apb_timer_wrapper.v`)**：One-shot / Auto-reload 模式、32-bit Prescaler、W1C Timeout Flag 與 `timer_irq` 輸出
- 兩組 APB Slave Wrapper 皆支援參數化 `WAIT_STATES`，可直接驗證 `PREADY == 0` 的 Pipeline Stall 行為

---

## System Architecture

```text
+--------------------------------------------------------------------------+
|                                 soc_top                                  |
|                                                                          |
|  +---------------------------+        +-------------------------------+  |
|  |        imem_rom           |        |       branch_predictor        |  |
|  |  0x0000_0000-0x0000_3FFF  |        |     64-entry BTB + 2-bit      |  |
|  +-------------+-------------+        +---------------+---------------+  |
|                | (Local IF)                           ^                  |
|                v                                      | IF/EX            |
|  +----------------------------------------------------+---------------+  |
|  |                       riscv_core (RV32I)                           |  |
|  |  if_stage -> id_stage -> ex_stage -> mem_stage -> wb_stage         |  |
|  |         (pipeline_regs / hazard_forwarding / regfile / alu)        |  |
|  +--------------------+----------------------------------+------------+  |
|                       | (Local MEM)                      | (APB Req)     |
|                       v                                  v               |
|  +---------------------------+        +-------------------------------+  |
|  |         dmem_ram          |        |          apb_bridge           |  |
|  |  0x0001_0000-0x0001_3FFF  |        |     IDLE -> SETUP -> ACCESS   |  |
|  +---------------------------+        +---------------+---------------+  |
|                                                       |                  |
|                                       +---------------v---------------+  |
|                                       |        apb_interconnect       |  |
|                                       +-------+---------------+-------+  |
|                                               | PSEL0         | PSEL1    |
|                                               v               v          |
|                                  +----------------+   +---------------+  |
|                                  |apb_gpio_wrapper|   |apb_timer_wrap |  |
|                                  |  + gpio_ctrl   |   |  + timer_ctrl |  |
|                                  |  0x4000_0000   |   |  0x4000_1000  |  |
|                                  +----------------+   +---------------+  |
+--------------------------------------------------------------------------+
```

---

## Memory Map

| Region | Bus / Path | Base Address | End Address | Size | Access | Description |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **IMEM (ROM)** | CPU IF Local | `0x0000_0000` | `0x0000_3FFF` | 16 KB | R / X | 指令記憶體（`$readmemh` 載入 `sw/test_soc.hex`） |
| **DMEM (RAM)** | CPU MEM Local | `0x0001_0000` | `0x0001_3FFF` | 16 KB | R / W | 資料記憶體（支援 byte enable） |
| **GPIO** | APB (`PSEL0`) | `0x4000_0000` | `0x4000_0FFF` | 4 KB | R / W | 32-bit GPIO 控制器 |
| **Timer** | APB (`PSEL1`) | `0x4000_1000` | `0x4000_1FFF` | 4 KB | R / W | 32-bit Timer 控制器 |

### GPIO Register Map (`0x4000_0000`)

| Offset | Name | Access | Reset | Description |
| :--- | :--- | :--- | :--- | :--- |
| `0x00` | `GPIO_DATA_OUT` | R/W | `0x0000_0000` | 輸出資料暫存器 |
| `0x04` | `GPIO_DATA_IN` | RO | External | 經 2-FF 同步後的外部腳位輸入 |
| `0x08` | `GPIO_DIR` | R/W | `0x0000_0000` | 方向控制（`1`: Output, `0`: Input） |
| `0x0C` | `GPIO_SET` | WO | `0x0000_0000` | 寫 `1` 的位元將 `GPIO_DATA_OUT` 設為 `1` |
| `0x10` | `GPIO_CLR` | WO | `0x0000_0000` | 寫 `1` 的位元將 `GPIO_DATA_OUT` 清為 `0` |

### Timer Register Map (`0x4000_1000`)

| Offset | Name | Access | Reset | Description |
| :--- | :--- | :--- | :--- | :--- |
| `0x00` | `TIMER_CTRL` | R/W | `0x0000_0000` | `[0]` Enable、`[1]` Auto-reload、`[2]` IRQ Enable |
| `0x04` | `TIMER_CMP` | R/W | `0xFFFF_FFFF` | 比較目標值（`COUNT == CMP` 時觸發） |
| `0x08` | `TIMER_COUNT` | R/W | `0x0000_0000` | 目前 32-bit 計數值 |
| `0x0C` | `TIMER_PRESCALE` | R/W | `0x0000_0000` | 預除頻值（每 `PRESCALE + 1` 個 cycle 遞增一次） |
| `0x10` | `TIMER_STATUS` | R/W1C | `0x0000_0000` | `[0]` Timeout Flag（寫 `1` 清除） |

---

## Repository Structure

```text
riscv-soc/
├── README.md
├── .gitignore
├── doc/
│   └── branch_predictor_readme.md   # Branch Predictor 詳細設計說明
├── rtl/
│   ├── core/                        # riscv_core、五階段模組、pipeline_regs、branch_predictor
│   ├── bus/                         # apb_bridge、apb_interconnect
│   ├── memory/                      # imem_rom、dmem_ram
│   ├── peripherals/                 # gpio_ctrl、timer_ctrl 與 APB Slave Wrappers
│   └── soc_top.v                    # 頂層 SoC
├── tb/
│   ├── tb_core.v                    # 基底 CPU Core 測試
│   ├── tb_branch_predictor.v        # Branch Predictor 單元測試
│   ├── tb_gpio.v                    # GPIO 單元測試
│   ├── tb_timer.v                   # Timer 單元測試
│   ├── tb_apb.v                     # APB 匯流排與 wait-state 測試
│   └── tb_soc.v                     # 整顆 SoC 雙組態整合測試 (WS=0 / WS=2)
├── sw/
│   ├── test_soc.s                   # 整機測試組合語言清單
│   └── test_soc.hex                 # 整機測試機器碼（供 IMEM 載入）
└── sim/
    └── run_vivado.tcl               # Vivado 自動建案與模擬腳本
```

---

## Simulation & Verification

### Vivado (`xsim`)
開啟 Vivado 後，在 **Tcl Console** 執行：

```tcl
source /home/sattlite/Project/riscv-soc/sim/run_vivado.tcl
```

### Icarus Verilog (`iverilog` + `vvp`)

```bash
# 整顆 SoC 雙組態整合模擬 (WAIT_STATES=0 / WAIT_STATES=2)
iverilog -g2001 -Wall -o sim/tb_soc.vvp rtl/core/*.v rtl/bus/*.v rtl/memory/*.v rtl/peripherals/*.v rtl/soc_top.v tb/tb_soc.v && vvp sim/tb_soc.vvp

# 單元測試
iverilog -g2001 -Wall -o sim/tb_branch_predictor.vvp rtl/core/branch_predictor.v tb/tb_branch_predictor.v && vvp sim/tb_branch_predictor.vvp
iverilog -g2001 -Wall -o sim/tb_gpio.vvp rtl/peripherals/gpio_ctrl.v tb/tb_gpio.v && vvp sim/tb_gpio.vvp
iverilog -g2001 -Wall -o sim/tb_timer.vvp rtl/peripherals/timer_ctrl.v tb/tb_timer.v && vvp sim/tb_timer.vvp
iverilog -g2001 -Wall -o sim/tb_apb.vvp rtl/bus/*.v rtl/peripherals/*.v tb/tb_apb.v && vvp sim/tb_apb.vvp
```

### Verification Summary

| Testbench | Scope | Status | Key Metrics |
| :--- | :--- | :--- | :--- |
| `tb_core` | 基底 5-stage RV32I 核心 | **PASS** | Forwarding、Load-Use、JAL/JALR、`apb_stall` 遮罩 |
| `tb_branch_predictor` | BTB + 2-bit PHT 單元 | **PASS** | Cold miss、四態飽和轉移、Tag alias miss |
| `tb_gpio` | GPIO 核心單元 | **PASS** | `DIR`/`DATA_OUT`/`SET`/`CLR`、2-FF 同步 |
| `tb_timer` | Timer 核心單元 | **PASS** | One-shot、Auto-reload、Prescaler、W1C IRQ |
| `tb_apb` | APB Bridge / Decoder / Wrappers | **PASS** | `IDLE→SETUP→ACCESS`、`WAIT_STATES=2`、`PSLVERR` |
| `tb_soc` (`WS=0`) | 整顆 SoC 整合（0 wait-state） | **PASS** | BP 更新 21、mispredict 5、命中率 **76%**、stall 32 cycles |
| `tb_soc` (`WS=2`) | 整顆 SoC 整合（2 wait-state） | **PASS** | BP 更新 20、mispredict 5、命中率 **75%**、stall 60 cycles |

