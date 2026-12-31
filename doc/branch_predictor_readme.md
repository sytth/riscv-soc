# Branch Predictor 設計說明（README）

- **檔案位置**：[branch_predictor.v](../rtl/core/branch_predictor.v)
- **架構類型**：**BTB（Branch Target Buffer） + 2-bit Saturating Counter（PHT）**
- **預設容量**：`ENTRIES = 64`（`INDEX_W = 6`，可直接透過參數調整）
- **單元測試**：[tb_branch_predictor.v](../tb/tb_branch_predictor.v)

---

## 1. 介面訊號定義

| 訊號名稱 | 方向 | 位寬 | 連接階段 | 功能說明 |
| :--- | :--- | :--- | :--- | :--- |
| `clk` | Input | 1 | 全域 | 同步時脈（上升緣更新 BTB / PHT） |
| `rst_n` | Input | 1 | 全域 | 低電位非同步重置 |
| `if_pc` | Input | 32 | IF (`if_stage.v`) | 目前擷取指令的 PC，用於查詢 BTB 與 PHT |
| `pred_taken` | Output | 1 | IF (`if_stage.v`) | 預測是否跳轉（`btb_hit && pht_state[1]`） |
| `pred_target` | Output | 32 | IF (`if_stage.v`) | BTB 命中時的預測跳轉目標位址；未命中輸出 `0` |
| `ex_update_en` | Input | 1 | EX (`ex_stage.v`) | 更新致能（僅條件分支與 `JAL`，且未處於 `apb_stall`） |
| `ex_pc` | Input | 32 | EX (`ex_stage.v`) | 實際執行分支指令的 PC |
| `ex_actual_taken` | Input | 1 | EX (`ex_stage.v`) | EX 階段算出的真實跳轉結果 |
| `ex_actual_target` | Input | 32 | EX (`ex_stage.v`) | EX 階段算出的真實目標位址 |

---

## 2. 內部資料結構與索引方式

因 RV32I 指令固定 4-byte 對齊，PC 的最低 2 bits (`[1:0]`) 固定為 `00` 而忽略：

```text
 31                    8 7          2 1  0
+-----------------------+------------+----+
|      Tag (24-bit)     | Index (6b) | 00 |
+-----------------------+------------+----+
```

- `btb_valid[0:63]`（1-bit）：該 entry 是否已記錄過分支指令。
- `btb_tag[0:63]`（24-bit）：PC 高位 Tag，用來避免不同位址映射到同一個 index 時發生誤命中（Tag Aliasing）。
- `btb_target[0:63]`（32-bit）：該分支指令上次實際跳轉的目標位址。
- `pht_state[0:63]`（2-bit）：2-bit 飽和計數器，重置初值為 **`2'b01`（Weakly Not Taken）**。

---

## 3. 預測與更新邏輯

### 3.1 IF 階段預測（組合邏輯，同拍輸出）
```verilog
btb_hit     = btb_valid[if_idx] && (btb_tag[if_idx] == if_tag);
pred_taken  = btb_hit && pht_state[if_idx][1];
pred_target = btb_hit ? btb_target[if_idx] : 32'd0;
```

### 3.2 2-bit 飽和計數器狀態轉移

```mermaid
stateDiagram-v2
    SN : 00 (Strong Not Taken)
    WN : 01 (Weak Not Taken) [Reset]
    WT : 10 (Weak Taken)
    ST : 11 (Strong Taken)

    SN --> WN : Taken
    SN --> SN : Not Taken
    WN --> WT : Taken
    WN --> SN : Not Taken
    WT --> ST : Taken
    WT --> WN : Not Taken
    ST --> ST : Taken
    ST --> WT : Not Taken
```

- **高於或等於 `2'b10`（`pht_state[1] == 1`）** 時預測 **Taken**；低於 `2'b10` 時預測 **Not Taken**。
- 單次偶然的反向結果（例如迴圈最後一次離開）只會將 `ST (11)` 退回 `WT (10)`，不會立刻翻轉預測方向，有效提升迴圈預測穩定度。

### 3.3 EX 階段更新規則（同步邏輯）
- **`ex_actual_taken == 1`**：
  - 寫入 `btb_valid = 1`、`btb_tag = ex_tag`、`btb_target = ex_actual_target`。
  - 若為新 entry（`!ex_tag_match`），直接設為 `2'b10`（Weak Taken），讓迴圈第二次迭代即可預測命中。
  - 若已命中（`ex_tag_match`），則飽和遞增（上限 `2'b11`）。
- **`ex_actual_taken == 0`**：
  - 若已命中（`ex_tag_match`），則飽和遞減（下限 `2'b00`）。
  - 若為新 entry（`!ex_tag_match`），則寫入 tag/target 並設為 `2'b01`（Weak Not Taken）。

---

## 4. 與 CPU Pipeline 的整合細節

1. **預測欄位隨管線傳遞**：`pipeline_regs.v` 的 `IF/ID` 與 `ID/EX` 皆保存 `pred_taken` 與 `pred_target`，供 EX 階段比對。
2. **Next-PC 優先權（`if_stage.v`）**：
   `ex_mispredict`（最高） > `pc_stall` > `pred_taken` > `pc + 4`
3. **Misprediction 判定與 Flush（`ex_stage.v`）**：
   - 當控制轉移指令在 EX 階段算出的方向或目標與預測不符時，拉高 `ex_mispredict`。
   - 同時沖刷 `IF/ID` 與 `ID/EX`（插入 NOP），不影響已進入 `MEM`/`WB` 的指令。
4. **`JALR` 排除規則**：
   - `JALR` 目標位址依賴暫存器且可能動態變動，因此會觸發 `ex_mispredict` 進行 redirect/flush，但 **`ex_update_en` 嚴格排除 `JALR`**，避免污染 BTB。
5. **APB Stall 遮罩**：
   - `ex_update_en = (ex_is_branch || ex_is_jal) && (!apb_stall)`，確保 `PREADY == 0` 凍結管線期間不會重複更新 PHT。

---

## 5. 驗證方法與結果

### 單元測試 (`tb_branch_predictor.v`)
```bash
iverilog -g2001 -Wall -o sim/tb_branch_predictor.vvp rtl/core/branch_predictor.v tb/tb_branch_predictor.v && vvp sim/tb_branch_predictor.vvp
```

涵蓋測項：
- `COLD_MISS`：未記錄過的 PC 預測 Not Taken。
- `FIRST_TAKEN_WT` / `SECOND_TAKEN_ST` / `SATURATED_ST`：驗證由 Weak Taken 飽和遞增至 Strong Taken。
- `TAG_ALIAS_MISS`：不同高位 Tag、相同 index 不誤命中。
- `ONE_MISS_ST_TO_WT` / `TWO_MISS_WT_TO_WN` / `THREE_MISS_SN` / `SATURATED_SN`：驗證反向飽和遞減。

### 整機 SoC 實測 (`tb_soc.v`)
- `WAIT_STATES = 0`：總更新 **21** 次、mispredict **5** 次、預測命中率 **76%**。
- `WAIT_STATES = 2`：總更新 **20** 次、mispredict **5** 次、預測命中率 **75%**。
- `apb_stall == 1` 期間誤更新次數皆為 **0**。
