# 8-Bit-Asynchronous-FIFO-SystemVerilog

A complete RTL implementation of an **8-depth, 8-bit Asynchronous FIFO** in SystemVerilog, coded in **Visual Studio Code** and synthesized, elaborated, and verified in **AMD Vivado (XSim)**—featuring dual independent clock domains (`wclk` and `rclk`), Gray-code pointer conversion, 2-flip-flop clock-domain crossing (CDC) synchronizers, full/empty boundary protection, and 5 targeted simulation waveforms.

---

## Project Overview

This project implements and verifies a complete **8-depth, 8-bit Asynchronous FIFO** from scratch in pure **SystemVerilog**. The design covers the full RTL development, schematic elaboration, and behavioral verification cycle using **VS Code** for RTL authoring and **AMD Vivado** for synthesis, RTL schematic inspection, and waveform verification.

The design consists of a top-level structural wrapper (`top_asyn_fifo`), a write pointer handler (`write_ptr`), a read pointer handler (`read_ptr`), two dual-flip-flop synchronizers (`synch_2ff` for `Wflipflop` and `Rflipflop`), and an 8 × 8-bit dual-port memory array (`mem_fifo`), verified through 5 dedicated SystemVerilog testbenches covering normal operation, overflow, underflow, simultaneous read/write, and mid-stream reset recovery.

---

## Directory Structure

```text
async_fifo_8bit/
├── top_asyn_fifo.sv                # Top-level structural wrapper integrating both clock domains
├── write_ptr.sv                    # Write domain pointer handler (b_wptr, g_wptr, full flag)
├── read_ptr.sv                     # Read domain pointer handler (b_rptr, g_rptr, empty flag)
├── synch_2ff.sv                    # 2-FF CDC synchronizers (Wflipflop & Rflipflop)
├── mem_fifo.sv                     # Dual-port 8 x 8-bit memory array
│
├── tb_normal.sv                    # TB1: Normal write and read sequence verification
├── tb_overflow.sv                  # TB2: Overflow boundary & full flag protection
├── tb_underflow.sv                 # TB3: Underflow boundary & empty flag protection
├── tb_sim_rw.sv                    # TB4: Simultaneous read/write using fork...join
├── tb_mid_reset.sv                 # TB5: Mid-stream active-low reset & recovery
│
├── ASYNC_FIFO.png                  # Architecture block diagram / RTL schematic
├── normal.png                      # Normal operation simulation waveform
├── overflow.png                    # Overflow protection simulation waveform
├── underflow.png                   # Underflow protection simulation waveform
├── read_write.png                  # Simultaneous R/W simulation waveform
├── mid_reset.png                   # Mid-stream reset simulation waveform
│
└── README.md                       # Project documentation & verification report
```

---

## Design Parameters

| Parameter | Value |
| :--- | :--- |
| `DATA_WIDTH` | 8 bits (`[7:0]`) |
| `FIFO_DEPTH` | 8 slots |
| `PTR_WIDTH` | 4 bits (`[3:0]`, extra MSB for wrap-around detection) |
| `CDC_METHOD` | Gray-code pointers + 2-flip-flop synchronizers |
| `Write Clock (wclk)` | 100 MHz (`10 ns` period / `#5` half-period) |
| `Read Clock (rclk)` | 62.5 MHz (`16 ns` period / `#8` half-period) |
| `Reset` | Active-low (`wrst_n`, `rrst_n`) |
| `Architecture` | Dual-Clock Asynchronous FIFO |

---

## FIFO Depth Calculation & Sizing

This design uses a fixed depth of **8 slots** (`FIFO_DEPTH = 8`, requiring 4-bit pointers for wrap-around detection) operating between a **100 MHz write clock (`wclk`, $T_w = 10\text{ ns}$)** and a **62.5 MHz read clock (`rclk`, $T_r = 16\text{ ns}$)**.

### Minimum Depth Formula
For a continuous back-to-back write burst of $B$ words with no idle cycles:

$$\text{Depth}_{\min} = B - \left\lfloor B \times \frac{f_r}{f_w} \right\rfloor$$

### Maximum Safe Burst Size (for `FIFO_DEPTH = 8`)
$$B_{\max} = \left\lfloor \frac{D}{1 - \frac{f_r}{f_w}} \right\rfloor = \left\lfloor \frac{8}{1 - \frac{62.5}{100}} \right\rfloor = \left\lfloor \frac{8}{0.375} \right\rfloor = \mathbf{21\text{ words}}$$

* **Example (16-word burst):** Writing 16 words takes $160\text{ ns}$, during which the 62.5 MHz read domain drains $\lfloor 160 / 16 \rfloor = 10$ words, requiring a minimum depth of $16 - 10 = \mathbf{6\text{ slots}}$.
* **Power-of-2 Requirement:** Rounding up to the nearest power of 2 ($2^3 = \mathbf{8}$) ensures Gray-code pointers transition by only **1 bit per increment** across the clock-domain crossing (CDC) boundary.

---

## Top-Level Interface & Port Map

Each signal belongs strictly to either the **Write (`wclk`)** or **Read (`rclk`)** clock domain:

| Port | Direction | Width | Clock Domain | Description |
| :--- | :--- | :--- | :--- | :--- |
| `wclk` | Input | 1 | Write | Write domain clock (100 MHz) |
| `wrst_n` | Input | 1 | Write | Active-low write domain reset |
| `w_en` | Input | 1 | Write | Write enable (ignored when `full = 1`) |
| `data_in` | Input | 8 | Write | 8-bit input data written into FIFO |
| `full` | Output | 1 | Write | Asserts `1` when all 8 slots are filled |
| `rclk` | Input | 1 | Read | Read domain clock (62.5 MHz) |
| `rrst_n` | Input | 1 | Read | Active-low read domain reset |
| `r_en` | Input | 1 | Read | Read enable (ignored when `empty = 1`) |
| `data_out` | Output | 8 | Read | 8-bit output data read from FIFO |
| `empty` | Output | 1 | Read | Asserts `1` when FIFO has no unread data |

---

## How It Works (Module Breakdown)

This **Asynchronous FIFO** safely transfers 8-bit data between a **100 MHz write domain (`wclk`)** and a **62.5 MHz read domain (`rclk`)** across five interconnected SystemVerilog modules:

### 1. Top-Level Wrapper (`top_asyn_fifo.sv`)
A pure structural wrapper with no internal logic of its own. It wires the two clock domains together, routes internal pointers (`b_wptr`, `b_rptr`, `g_wptr`, `g_rptr`, `g_wptr_synch`, `g_rptr_synch`), and exposes the external interface:
* **Write Domain (`wclk`):** `wclk`, `wrst_n`, `w_en`, `data_in[7:0]`, `full`
* **Read Domain (`rclk`):** `rclk`, `rrst_n`, `r_en`, `data_out[7:0]`, `empty`

### 2. Write Pointer Handler (`write_ptr.sv` / `w_handler`)
Operates strictly on `wclk` / `wrst_n`. Manages write addressing, Gray-code conversion, and overflow protection:
* **4-Bit Binary Pointer (`b_wptr[3:0]`):** Uses 3 bits (`[2:0]`) to address the 8 memory slots and **1 extra MSB** to distinguish full from empty after wrap-around. Increments when `w_en && !full`.
* **Gray-Code Pointer (`g_wptr[3:0]`):** Converts `b_wptr_next` using `b_wptr_next ^ (b_wptr_next >> 1)` and registers it on `wclk` so only a clean, glitch-free signal crosses the clock boundary.
* **Full Flag (`full`):** Asserts `1` when the top two MSBs of `g_wptr_next` are inverted relative to `g_rptr_synch` and the lower bits match:
  ```systemverilog
  wfull = (g_wptr_next == {~g_rptr_synch[3:2], g_rptr_synch[1:0]});
  ```
  Blocks further writes whenever `full = 1` to prevent overwriting unread data.

### 3. Read Pointer Handler (`read_ptr.sv` / `r_handler`)
Operates strictly on `rclk` / `rrst_n`. Manages read addressing, Gray-code conversion, and underflow protection:
* **4-Bit Binary Pointer (`b_rptr[3:0]`):** Increments when `r_en && !empty`; lower 3 bits (`[2:0]`) select the oldest unread slot in `mem_fifo`.
* **Gray-Code Pointer (`g_rptr[3:0]`):** Registered Gray-code version of `b_rptr_next` sent back to the write domain.
* **Empty Flag (`empty`):** Asserts `1` on reset and whenever `g_rptr_next` catches up to `g_wptr_synch`:
  ```systemverilog
  rempty = (g_rptr_next == g_wptr_synch);
  ```
  Blocks further reads whenever `empty = 1` to prevent reading invalid or stale data.

### 4. 2-FF CDC Synchronizers (`synch_2ff.sv` — `Wflipflop` & `Rflipflop`)
Two dual-flip-flop synchronizers bridge the clock-domain crossing (CDC) boundary:
* **`Wflipflop` (`wclk` domain):** Synchronizes `g_rptr` → `g_rptr_synch`.
* **`Rflipflop` (`rclk` domain):** Synchronizes `g_wptr` → `g_wptr_synch`.

Passing a signal through two flip-flops in series gives any metastable state on the first flip-flop (`q1`) one full clock cycle to settle before the second flip-flop (`q2`) samples it. Combined with **Gray code** (where only **1 bit changes per increment**), the destination clock always samples either the old or new pointer value—never a corrupt intermediate number. Because synchronization takes 2–3 clock cycles, `full` and `empty` behave **pessimistically**, guaranteeing no overflow or underflow.

### 5. Dual-Port Memory (`mem_fifo.sv` / `memory`)
An **8 × 8-bit register array** (`64 bits` total) with independent read and write ports:
* **Write Port (`wclk`):** Writes `mem[b_wptr[2:0]] <= data_in` on `posedge wclk` when `w_en && !full`.
* **Read Port (`rclk`):** Reads `data_out <= mem[b_rptr[2:0]]` on `posedge rclk` when `r_en && !empty`.

Because data sits safely in memory while `g_wptr` takes 2 `rclk` cycles to synchronize and drop `empty`, the data itself is already stable by the time the read domain accesses it and requires no separate synchronizer.

### Data Flow Summary
1. When `w_en = 1` and `full = 0`, `data_in` is written into `mem_fifo[b_wptr[2:0]]`, and `write_ptr` increments `b_wptr` and `g_wptr`.
2. `Rflipflop` synchronizes `g_wptr` across 2 `rclk` edges into `g_wptr_synch`.
3. `read_ptr` detects `g_rptr != g_wptr_synch` and drops `empty` to `0`.
4. When `r_en = 1` and `empty = 0`, `mem_fifo` drives `data_out`, and `read_ptr` increments `b_rptr` and `g_rptr`.
5. `Wflipflop` synchronizes `g_rptr` across 2 `wclk` edges back into `g_rptr_synch`, clearing `full` so the slot can be reused.

---

## RTL Schematic & Simulation Waveform

### Elaborated RTL Schematic (AMD Vivado)
![Asynchronous FIFO RTL Schematic](ASYNC_FIFO.png)

### Behavioral Simulation Waveforms (AMD Vivado)
* **Normal Operation (`tb_normal.sv`):**
  ![Normal Operation](normal.png)
* **Overflow Protection (`tb_overflow.sv`):**
  ![Overflow Protection](overflow.png)
* **Underflow Protection (`tb_underflow.sv`):**
  ![Underflow Protection](underflow.png)
* **Simultaneous Read & Write (`tb_sim_rw.sv`):**
  ![Simultaneous Read and Write](read_write.png)
* **Mid-Stream Reset (`tb_mid_reset.sv`):**
  ![Mid-Stream Reset](mid_reset.png)

---

## List of Verification Checks

| Check ID | Testbench File | Verification Stage | Expected Behavior | Status |
| :--- | :--- | :--- | :--- | :--- |
| `VC01` | `tb_normal.sv` | Normal Operation | Writes `29, 3, 7` on `wclk`, reads back `29, 3, 7` in exact FIFO order on `rclk` | `[PASS]` |
| `VC02` | `tb_overflow.sv` | Overflow Protection | Writes `11–88`, asserts `full = 1`, blocks extra writes (`99, 111`), clears `full` via 2-FF sync once reading begins | `[PASS]` |
| `VC03` | `tb_underflow.sv` | Underflow Protection | Blocks reads while `empty = 1` after reset; writes `10, 20, 30`, reads 5 times without corrupting `rptr` or outputting garbage | `[PASS]` |
| `VC04` | `tb_sim_rw.sv` | Simultaneous R/W | Fills 4 slots (`10–40`), drives `w_en = 1` and `r_en = 1` in parallel (`fork...join`), reads `10–80` cleanly in order | `[PASS]` |
| `VC05` | `tb_mid_reset.sv` | Mid-Stream Reset | Writes `10–40`, asserts `wrst_n = 0` & `rrst_n = 0` mid-transfer; `empty` jumps to `1`; post-reset writes `201, 202` read cleanly with no stale data | `[PASS]` |

---

## Running the Simulation

### In AMD Vivado (Primary Workflow)

1. Open **AMD Vivado** and create a new RTL Project (`async_fifo_new`).
2. Add `top_asyn_fifo.sv`, `write_ptr.sv`, `read_ptr.sv`, `synch_2ff.sv`, and `mem_fifo.sv` as **Design Sources**.
3. Add the 5 testbenches (`tb_normal.sv`, `tb_overflow.sv`, `tb_underflow.sv`, `tb_sim_rw.sv`, `tb_mid_reset.sv`) as **Simulation Sources**.
4. Right-click the testbench you want to verify (e.g., `tb_overflow`) → **Set as Top**.
5. Click **Flow Navigator → Simulation → Run Simulation → Run Behavioral Simulation**.
6. Right-click `data_in[7:0]` and `data_out[7:0]` → **Radix → Unsigned Decimal**, press **Zoom Fit (`Shift + F6`)**, and inspect the waveform and Tcl Console output:

```text
Time 115000 | w_en=1 data_in=88 full=0 || r_en=0 data_out=xx empty=0
Time 125000 | w_en=1 data_in=99 full=1 || r_en=0 data_out=xx empty=0
```

---

## Known Issues Found & Resolved During Verification

Three issues were identified and resolved during Vivado simulation:

1. **Testbench File Type Mismatch (`tb_normal.v` → `tb_normal.sv`)** — Vivado failed the `xvlog` compile step when SystemVerilog types (`logic`) were compiled under a `.v` Verilog file extension; resolved by converting the testbenches to `.sv` (SystemVerilog).
2. **XSim Log Lock (`simulate.log`)** — Stale `xsim.exe` / `xsimk.exe` background processes held a lock on `simulate.log` when rerunning simulations; resolved by terminating the active simulation session cleanly before launching a new run.
3. **Waveform Radix Interpretation** — Hexadecimal defaults in Vivado made decimal test vectors (`11–88`, `99`, `111`) appear as `0b–58`, `63`, `6f`; resolved by switching `data_in` and `data_out` radix to **Unsigned Decimal**.

---

## Requirements

* **Visual Studio Code** (with Verilog-HDL / SystemVerilog extension for RTL editing)
* **AMD Vivado Design Suite** (for RTL synthesis, schematic elaboration, and behavioral simulation)
* Pure **SystemVerilog** — no external IP cores required

---

## Author

**Abhay** — Digital Design / VLSI Project (`8-Bit Asynchronous FIFO`)