# 四模式 Profile 波形验证保姆级指南

本文只针对复制工程：

`E:\Project\MLDSA\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN`

不要在源工程 `PQC_HW_ACC_IP` 里做这些波形验证。这样你看 KEM NTT 原工程波形、做 profile 集成验证、做 DSA/KEM 新模式验证时互不干扰。

## 1. 这份波形要证明什么

目标不是只看“仿真跑起来了”，而是用波形按阶段证明四件事：

1. 模式确实切对了。
2. 输入确实通过 `Rm_tvalid && Rm_tready` 写进 bank。
3. 写完 bank 后，PQC 的 `bank/addr/value` 和参考 COE 一一对应。
4. compute 阶段确实使用对应 ROM profile 的 twiddle。
5. write/readout 阶段确实输出 256 项，`out_idx` 最终到 256。

四种模式如下：

| 模式 | KAD_Mode | Multi_Mode | ROM profile | 说明 |
|---|---:|---:|---|---|
| KEM NTT | 1 | 1 | KEM | ML-KEM NTT |
| KEM INTT | 1 | 0 | KEM | ML-KEM INTT |
| DSA NTT | 0 | 1 | DSA | ML-DSA NTT |
| DSA INTT | 0 | 0 | DSA | ML-DSA INTT |

边界必须说清楚：

本工程证明的是“同一套 RTL 模板 + 同一个 `rom_tw_INTT_NTT` ROM IP 结构，在 KEM/DSA 两套 ROM profile 下四模式功能正确”。不声称一个 bitstream 同时装下 KEM 和 DSA 全部 twiddle。

## 2. 一键打开四种模式波形

先确保四模式仿真 snapshot 已经生成。如果还没跑过，先执行：

```powershell
cd E:\Project\MLDSA
.\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\manual_xsim_4mode_alignment\run_profile_alignment.ps1
```

然后分别打开波形：

```powershell
cd E:\Project\MLDSA

.\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\open_profile_wave.ps1 -Mode kem_ntt  -RunTime "10us"
.\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\open_profile_wave.ps1 -Mode kem_intt -RunTime "10us"
.\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\open_profile_wave.ps1 -Mode dsa_ntt  -RunTime "10us"
.\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\open_profile_wave.ps1 -Mode dsa_intt -RunTime "10us"
```

如果你想强制先重跑四模式仿真再打开波形：

```powershell
.\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\open_profile_wave.ps1 -Mode kem_ntt -RunTime "10us" -RebuildSnapshots
```

注意：不要手动在 xsim 命令里传 Windows 反斜杠 Tcl 路径，例如 `E:\...\profile_wave_setup.tcl`，xsim Tcl 会把 `\t` 之类当转义字符。推荐只用上面的 PowerShell 入口。

## 3. 波形脚本做了什么

入口脚本：

`E:\Project\MLDSA\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\open_profile_wave.ps1`

它会自动做三件事：

1. 根据 `-Mode` 切 ROM profile。
   - `kem_ntt/kem_intt` 使用 KEM profile。
   - `dsa_ntt/dsa_intt` 使用 DSA profile。
2. 检查对应 xsim snapshot 是否存在。
3. 调用：
   `E:\Project\MLDSA\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\tools\profile_wave_setup.tcl`

Tcl 脚本会自动加波形。Vivado 当前命令集不支持 `add_wave -group`，所以脚本用 `add_wave -divider` 做阶段分组。你在 Wave 窗口里看到的 `00 PROFILE AND MODE`、`01 TOP FSM` 这些 divider，就是我们要看的 group。

## 4. 12 个波形 group 怎么看

### 00 PROFILE AND MODE

信号：

| 信号 | 作用 | 理论表现 |
|---|---|---|
| `clk` | 时钟 | 持续翻转。所有状态、握手、bank 写入都按上升沿推进。 |
| `aresetn` | 低有效复位 | 开始为 0，之后拉高为 1。只有拉高后才进入有效流程。 |
| `start` | 启动脉冲/启动信号 | 复位后出现有效启动，使 FSM 从 idle 进入 read。 |
| `KAD_Mode` | KEM/DSA 选择 | KEM 为 1，DSA 为 0。整个仿真期间应保持稳定。 |
| `Multi_Mode` | NTT/INTT 选择 | NTT 为 1，INTT 为 0。整个仿真期间应保持稳定。 |

四种模式应看到：

| Mode | `KAD_Mode` | `Multi_Mode` |
|---|---:|---:|
| `kem_ntt` | 1 | 1 |
| `kem_intt` | 1 | 0 |
| `dsa_ntt` | 0 | 1 |
| `dsa_intt` | 0 | 0 |

录屏讲法：

“我先确认模式线。这里 `KAD_Mode` 决定 KEM 还是 DSA，`Multi_Mode` 决定 NTT 还是 INTT。四种模式不是靠换 testbench 名字猜出来的，而是波形上这两根线实际固定在对应值。”

### 01 TOP FSM: read -> compute -> write

信号：

| 信号 | 作用 | 理论表现 |
|---|---|---|
| `cur_state/next_state` | 顶层状态机状态 | 从 idle 进入 read，再进入 compute，再进入 write。 |
| `read_working` | 输入写 bank 阶段 | 输入阶段为 1，其它阶段为 0。 |
| `compu_working` | NTT/INTT 计算阶段 | compute 阶段为 1。 |
| `write_working` | 输出/readout 阶段 | readout 输出阶段为 1。 |
| `read_start/read_done` | read 阶段边界 | read_start 触发输入，read_done 表示 256 项输入写完。 |
| `compute_start/compute_done` | compute 阶段边界 | compute_start 后进入蝶形计算，compute_done 后进入 readout。 |
| `write_start/write_done` | write/readout 边界 | write_start 后开始输出，write_done 后结束。 |
| `module_done` | 本次 NTT/INTT 完成 | 最后拉高，表示该模式一次完整流程结束。 |

理论上最重要的形状：

```text
read_working  : ____████████____________________________
compu_working : ____________████████████________________
write_working : ________________________████████________
```

三个阶段不应该大面积重叠。它们是你录屏时最重要的主线。

录屏讲法：

“这里我按阶段看，不直接跳到结果。先是 read_working，说明输入正在写入四个 bank；然后 compu_working，说明 top_NTT 开始做蝶形计算；最后 write_working，说明 KAD_NTT_mem_write 从 bank 读出结果并送到 AXI 输出。”

### 02 INPUT AXI HANDSHAKE

信号：

| 信号 | 作用 | 理论表现 |
|---|---|---|
| `Rm_tvalid` | testbench 提供输入有效 | read 阶段内拉高，送输入数据。 |
| `Rm_tready` | DUT 接收输入准备好 | read 阶段内拉高。 |
| `Rm_tlast` | 最后一拍输入 | 最后一个输入 beat 附近拉高。 |
| `Rm_tdata` | 输入数据总线 | 每拍打包两个系数。 |
| `in_idx` | testbench 输入计数 | 每次有效握手加 2，最终到 256。 |
| `send_done` | 输入发送结束 | 256 项输入送完后拉高。 |

有效输入只在：

```text
Rm_tvalid == 1 && Rm_tready == 1
```

理论值：

- KEM NTT：raw 输入是 1..256，低/高 lane 每拍两个值。
- DSA NTT：raw 输入也是 1..256，最终 bank 排列必须和 DSA COE 对齐。
- KEM INTT：raw stimulus 由 KEM INTT 四个 COE 反推生成，用来保证写 bank 后和 `KEM_Bank_group_intt_0..3.coe` 对齐。
- DSA INTT：输入按 DSA COE bank 排列生成，用来保证写 bank 后和 `DSA_Bank_group_0..3.coe` 对齐。

录屏讲法：

“这里不能只看 `Rm_tdata` 有数字。真正有效的是 `Rm_tvalid && Rm_tready` 同时为 1 的拍。每个有效拍送两个系数，所以 `in_idx` 每次加 2，最后到 256。”

### 03 INPUT WRITE BANK SCHEDULER

信号：

| 信号 | 作用 | 理论表现 |
|---|---|---|
| `u_KAD_NTT_mem_read/counter` | 输入写入主计数 | read 阶段递增，用于安排写 bank。 |
| `counter_1` | 延迟/辅助计数 | 和写 bank 时序对齐。 |
| `rev_counter` | 地址重排相关计数 | 体现输入到 bank 的排列规则。 |
| `data1/data2` | 从 `Rm_tdata` 拆出的两个输入系数 | KEM 看低 12 bit，DSA 看低 23 bit。 |
| `rd_en` | 输入接收使能 | 有效输入阶段为 1。 |
| `module_start` | mem_read 模块启动状态 | read 早期变化。 |
| `coef_wea/web_bram*` | bank A/B 口写使能 | 写 bank 的拍为 1。 |
| `coef_addra/addrb_bram*` | 写 bank 地址 | 每个 bank 地址应覆盖 0..63。 |
| `coef_dina/dinb_bram*` | 写入 bank 的值 | 应和对应 COE 的 `bank/addr/value` 一致。 |

这是证明 COE 对齐最关键的一组。你在波形上可以抽几个代表点：

- bank0 addr0。
- bank0 addr1。
- bank1 addr0。
- bank2 addr0。
- bank3 addr63。

再用 CSV evidence 证明全量 256 项：

| 模式 | COE 对齐 evidence |
|---|---|
| KEM NTT | `profile_alignment\kem_ntt\kem_ntt_input_precompute_bank_vs_reference_coe.csv` |
| KEM INTT | `profile_alignment\kem_intt\kem_intt_coe_input_input_precompute_bank_vs_reference_coe.csv` |
| DSA NTT | `profile_alignment\dsa_ntt\dsa_ntt_input_precompute_bank_compare.csv` |
| DSA INTT | `profile_alignment\dsa_intt\dsa_intt_input_precompute_bank_compare.csv` |

录屏讲法：

“我在波形上看代表性的 bank/addr/value。比如某一拍 `coef_wea_bram0=1`，`coef_addra_bram0=0`，这拍 `coef_dina_bram0` 就是写入 bank0 addr0 的值。这个值不是随便认为正确，而是和参考工程四个 COE 的对应项比较。波形展示过程，CSV 证明全量 256 项。”

### 04 COE ALIGNMENT EVIDENCE HOOKS

信号：

| 信号 | 作用 | 理论表现 |
|---|---|---|
| `input_data` | testbench 内部 raw input 数组 | 不同模式输入来源不同。 |
| `dut_out` | testbench 捕获的 DUT 输出数组 | 输出握手时逐项写入。 |
| `read_dump_done` | read bank snapshot 已导出 | read 阶段结束后拉高。 |
| `compute_dump_done` | compute bank snapshot 已导出 | compute 后/write 前拉高。 |
| `capture_complete` | 256 项输出捕获完成 | `out_idx` 到 256 后拉高。 |

这些信号主要用于把波形和 evidence 文件对应起来。你录视频时不需要展开整个数组，只需要说明：

“testbench 在 read 完成后 dump 一次 bank，在 compute 后 dump 一次 bank，在 final output 后 dump 256 项输出。summary 里的 PASS 就来自这些 dump 文件。”

### 05 COMPUTE CONTROL AND ADDRESS

信号：

| 信号 | 作用 | 理论表现 |
|---|---|---|
| `u_top_NTT/rd_addr` | compute 阶段读 bank 地址 | compute 阶段规律变化。 |
| `u_top_NTT/wr_addr` | compute 阶段写回地址 | 和蝶形 stage 对应变化。 |
| `u_top_NTT/switch` | bank/PE 交换控制 | 某些 stage 切换读写路径。 |
| `u_top_NTT/layer`、`level` | NTT/INTT 层级控制 | compute 过程中分层推进。 |
| `PE1_out_0..3` | PE 输出结果 | compute 阶段出现有效计算值。 |

理论表现：

- `compu_working=1` 时，这组信号才是主要观察对象。
- `rd_addr/wr_addr` 不应该固定不动。
- `PE1_out_*` 在 compute 过程中应持续变化。
- KEM 值域看 12-bit/模 3329，DSA 值域看 23-bit/模 8380417。

录屏讲法：

“compute 阶段不是看 AXI 输出，而是看 top_NTT 内部地址、switch、PE 输出和 twiddle。这里 `rd_addr/wr_addr` 在推进，`PE1_out_*` 在变化，说明确实进入蝶形计算。”

### 06 TWIDDLE ROM PROFILE

信号：

| 信号 | 作用 | 理论表现 |
|---|---|---|
| `rom_tw_cnt` | twiddle ROM 地址 | 不同 profile/mode 访问不同地址区。 |
| `tw` | ROM 原始输出 | KEM profile 为 69-bit 容器中有效 36-bit；DSA 为 69-bit 三个 23-bit。 |
| `tw1/tw2/tw3` | 拆分后的三个 twiddle | KEM 用 12-bit，DSA 用 23-bit。 |

拆分规则来自 `rom_tw.v`：

```verilog
assign tw1 = KAD_Mode ? {11'd0, tw[35:24]} : tw[68:46];
assign tw2 = KAD_Mode ? {11'd0, tw[23:12]} : tw[45:23];
assign tw3 = KAD_Mode ? {11'd0, tw[11:0]}  : tw[22:0];
```

理论地址范围：

| 模式 | ROM profile | `rom_tw_cnt` 理论区间 |
|---|---|---|
| KEM NTT | KEM | 0..127 |
| KEM INTT | KEM | 128..255 |
| DSA NTT | DSA | 0..255 |
| DSA INTT | DSA | 256..511 |

解释：

- KEM profile 只有 KEM 的 256 行，NTT/INTT 共用这 256 行的不同时段。
- DSA profile 有 512 行，NTT 使用前半，INTT 使用后半。
- 因为单 ROM 深度仍是 512，所以 KEM 和 DSA 不能同一个 ROM 内容同时存在，必须切 profile。

录屏讲法：

“这里我看 `rom_tw_cnt` 和 `tw1/tw2/tw3`。KEM 模式下 `KAD_Mode=1`，twiddle 从 `tw[35:0]` 拆成三个 12-bit 值；DSA 模式下 `KAD_Mode=0`，twiddle 从 `tw[68:0]` 拆成三个 23-bit 值。DSA INTT 会访问 256..511 区间，这就是为什么 DSA profile 必须有 512 行。”

### 07 COMPUTE BANK READ VALUES

信号：

| 信号 | 作用 | 理论表现 |
|---|---|---|
| `coef_douta_bram0..3` | compute/readout 从 bank A 口读出的值 | compute 阶段随地址变化。 |
| `coef_doutb_bram0..3` | compute/readout 从 bank B 口读出的值 | compute 阶段随地址变化。 |

理论表现：

- read 阶段刚结束后，这些值对应 precompute bank。
- compute 阶段中，这些值作为蝶形输入。
- write/readout 阶段中，这些值作为输出来源。

录屏讲法：

“bank 是整个验证的中间对象。输入写进去后，compute 从 bank 读；compute 写回后，readout 再从 bank 读。所以 bank read values 是连接 input、compute、output 三层证明的关键。”

### 08 COMPUTE BANK WRITE VALUES

信号：

| 信号 | 作用 | 理论表现 |
|---|---|---|
| `u_top_NTT/coef_wea_bram*` | compute 写回使能 | compute 阶段出现有效写。 |
| `u_top_NTT/coef_addra_bram*` | compute 写回地址 | compute 阶段按蝶形 schedule 变化。 |
| `u_top_NTT/coef_dina_bram*` | compute 写回数据 | PE 计算结果写回 bank。 |

这组证明 compute 不是只读不写。compute 后的全量正确性看：

| 模式 | compute evidence |
|---|---|
| KEM NTT | `profile_alignment\kem_ntt\kem_ntt_compute_after_bank_compare.csv` |
| KEM INTT | `profile_alignment\kem_intt\kem_intt_coe_input_compare_compute_after_banks.csv` |
| DSA NTT | `profile_alignment\dsa_ntt\dsa_ntt_compute_after_bank_compare.csv` |
| DSA INTT | `profile_alignment\dsa_intt\dsa_intt_compute_after_bank_compare.csv` |

录屏讲法：

“这组看 compute 写回。`coef_wea_bram*` 为 1 的时候，`coef_addra_bram*` 和 `coef_dina_bram*` 表示 PE 结果写回哪个 bank 和地址。最终 compute 后 bank 的 256 项和 reference 对齐，证据在 compute compare CSV。”

### 09 READOUT SCHEDULER

信号：

| 信号 | 作用 | 理论表现 |
|---|---|---|
| `cnt_128` | INTT readout 主计数 | INTT 模式下用于 `Ws_tvalid` 窗口。 |
| `cnt_128_ntt` | NTT readout 主计数 | NTT 模式下用于 `Ws_tvalid` 窗口。 |
| `ntt_out_issue` | NTT 输出 issue 号 | NTT readout 排程辅助。 |
| `ntt_out_bank_d1/d2/d3` | NTT 输出 bank 选择流水 | NTT readout 时决定从哪个 bank 取数。 |
| `cnt_30/cnt_31/cnt_2` | readout 分段计数 | 用于跨 bank 输出顺序。 |
| `data1/data2` | readout 当前两个输出候选值 | 最终打包进 `Ws_tdata`。 |

`Ws_tvalid` 窗口来自 `KAD_NTT_mem_write.v`：

```verilog
assign Ws_tvalid =
    (Multi_Mode && cnt_128_ntt >= 8'd3 && cnt_128_ntt < 8'd131) |
    (!Multi_Mode && cnt_128 >= 8'd3 && cnt_128 < 8'd131);
```

理论表现：

- NTT：重点看 `cnt_128_ntt` 从 0 推进到 131。
- INTT：重点看 `cnt_128` 从 0 推进到 131。
- 有效输出窗口是计数 3 到 130，共 128 个 beat。
- 每个 beat 输出两个系数，所以 128 beat x 2 = 256 项。

录屏讲法：

“这里是输出调度器。NTT 看 `cnt_128_ntt`，INTT 看 `cnt_128`。有效输出不是从 0 开始，而是计数到 3 后 `Ws_tvalid` 才有效，一直到小于 131。128 个有效 beat，每拍两个系数，正好 256 项。”

### 10 READOUT BANK ADDRESS

信号：

| 信号 | 作用 | 理论表现 |
|---|---|---|
| `u_KAD_NTT_mem_write/coef_ena_bram*` | readout 读 bank 使能 | write/readout 阶段拉高。 |
| `coef_addra_bram*` | readout A 口地址 | readout 阶段按排程变化。 |
| `coef_addrb_bram*` | readout B 口地址 | 通常和 A 口形成成对输出。 |

理论表现：

- `write_working=1` 时，这组地址开始活动。
- `data1/data2` 应来自这些 bank address 对应的 bank 输出。
- final output 的一一对应关系通过 readout map 证明。

readout map evidence：

| 模式 | readout evidence |
|---|---|
| KEM NTT | `profile_alignment\kem_ntt\kem_ntt_final_output_multiset_delta.csv`，当前 KEM NTT 口径为 final multiset |
| KEM INTT | `profile_alignment\kem_intt\kem_intt_coe_input_final_output_readout_map.csv` |
| DSA NTT | `profile_alignment\dsa_ntt\dsa_ntt_final_output_readout_map.csv` |
| DSA INTT | `profile_alignment\dsa_intt\dsa_intt_final_output_readout_map.csv` |

### 11 OUTPUT AXI HANDSHAKE

信号：

| 信号 | 作用 | 理论表现 |
|---|---|---|
| `Ws_tvalid` | DUT 输出有效 | readout 有效窗口内为 1。 |
| `Ws_tready` | testbench 接收准备好 | 通常保持 1。 |
| `Ws_tdata` | 输出数据总线 | 每拍两个系数。 |
| `out_idx` | 输出捕获计数 | 每次有效输出加 2，最终到 256。 |

有效输出只在：

```text
Ws_tvalid == 1 && Ws_tready == 1
```

lane 解释：

- KEM：`Ws_tdata = {20'b0, data1[11:0], 20'b0, data2[11:0]}`
  - 低 12 bit 是一个输出。
  - `[43:32]` 是另一个输出。
- DSA：`Ws_tdata = {9'b0, data1, 9'b0, data2}`
  - 低 23 bit 是一个输出。
  - `[54:32]` 是另一个输出。

testbench 捕获顺序：

```text
out_idx     <= low lane
out_idx + 1 <= high lane
out_idx     每个有效 beat 加 2
```

理论表现：

- `Ws_tvalid && Ws_tready` 有 128 个有效 beat。
- `out_idx` 最终到 256。
- `capture_complete` 最后拉高。

录屏讲法：

“这里看最终输出。不是 `Ws_tdata` 有值就算输出，必须 `Ws_tvalid && Ws_tready` 同时为 1。每拍两个系数，所以 `out_idx` 每拍加 2，最后到 256。”

### 12 MODE SPECIFIC OUTPUT CHECK

信号：

| 信号 | 作用 | 理论表现 |
|---|---|---|
| `last_output_beat` | 最后一拍输出标记 | 最后一个有效输出 beat 附近拉高。 |
| `capture_complete` | 输出捕获完成 | 256 项捕获完成后为 1。 |
| `expected_out/golden_out/ref_out` | 某些 testbench 的参考输出数组 | 有些模式存在，有些模式没有；脚本只加存在的。 |

这组不是每个 testbench 都完全一样，所以脚本用了“存在才加入”的策略。

## 5. 四种模式分别怎么讲

### KEM NTT

启动命令：

```powershell
.\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\open_profile_wave.ps1 -Mode kem_ntt -RunTime "10us"
```

必讲点：

1. `KAD_Mode=1`，`Multi_Mode=1`。
2. ROM profile 是 KEM。
3. 输入 raw stimulus 是 1..256。
4. 写 bank 后和 `KEM_Bank_group_0..3.coe` 对齐。
5. `rom_tw_cnt` 主要在 KEM NTT 区间 0..127。
6. `tw1/tw2/tw3` 是三个 12-bit KEM twiddle。
7. `out_idx` 到 256。

### KEM INTT

启动命令：

```powershell
.\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\open_profile_wave.ps1 -Mode kem_intt -RunTime "10us"
```

必讲点：

1. `KAD_Mode=1`，`Multi_Mode=0`。
2. ROM profile 是 KEM。
3. 输入 stimulus 由 KEM INTT COE 生成，不是简单声称 1..256。
4. 写 bank 后和 `KEM_Bank_group_intt_0..3.coe` 对齐。
5. `rom_tw_cnt` 主要在 KEM INTT 区间 128..255。
6. INTT readout 看 `cnt_128`，不是只看 `cnt_128_ntt`。
7. `out_idx` 到 256。

### DSA NTT

启动命令：

```powershell
.\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\open_profile_wave.ps1 -Mode dsa_ntt -RunTime "10us"
```

必讲点：

1. `KAD_Mode=0`，`Multi_Mode=1`。
2. ROM profile 是 DSA。
3. DSA 数据按 23-bit、模 `q=8380417` 看。
4. raw 输入是 1..256，但写 bank 后必须和 `DSA_Bank_group_0..3.coe` 对齐。
5. `rom_tw_cnt` 主要在 DSA NTT 区间 0..255。
6. `tw1/tw2/tw3` 是三个 23-bit DSA twiddle。
7. `out_idx` 到 256。

### DSA INTT

启动命令：

```powershell
.\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\open_profile_wave.ps1 -Mode dsa_intt -RunTime "10us"
```

必讲点：

1. `KAD_Mode=0`，`Multi_Mode=0`。
2. ROM profile 是 DSA。
3. 输入按 DSA COE bank 排列生成，写 bank 后和 `DSA_Bank_group_0..3.coe` 对齐。
4. `rom_tw_cnt` 主要在 DSA INTT 区间 256..511。
5. INTT readout 看 `cnt_128`。
6. DSA 输出 lane 看 23-bit：低 lane `Ws_tdata[22:0]`，高 lane `Ws_tdata[54:32]`。
7. `out_idx` 到 256。

## 6. 波形和全量证明怎么对应

波形用于证明过程和代表性点：

- 模式线是否正确。
- read/compute/write 三阶段是否按顺序发生。
- 输入握手是否真实发生。
- bank 写入地址和值是否能在代表点对上 COE。
- ROM twiddle 地址是否进入对应 profile 区间。
- 输出是否 128 beat、256 项。

全量 256 项证明看 summary/evidence：

`E:\Project\MLDSA\simulation_artifacts\pqc1027_bank_maps\profile_alignment\alignment_profile_summary.csv`

当前功能验证结果：

```text
KEM NTT:  PASS
KEM INTT: PASS
DSA NTT:  PASS
DSA INTT: PASS
```

## 7. 录屏推荐讲稿

可以直接照着讲：

```text
我现在演示的是复制工程 PQC_HW_ACC_IP_PROFILE_ALIGN，不动原始 PQC_HW_ACC_IP 工程。

这个集成方案保留一个 rom_tw_INTT_NTT ROM IP，不新增 ROM，也不扩 ROM 深度。
因为单个 ROM 内容不能同时装下 KEM 和 DSA 的全部 twiddle，所以这里采用 ROM profile：
KEM profile 验证 KEM NTT 和 KEM INTT，
DSA profile 验证 DSA NTT 和 DSA INTT。

我先看模式线。
KAD_Mode 决定 KEM 还是 DSA，Multi_Mode 决定 NTT 还是 INTT。
然后我看 FSM，流程应该是 read_working、compu_working、write_working 依次出现。

read 阶段我看 Rm_tvalid 和 Rm_tready。
只有两者同时为 1，输入才真正被 DUT 接收。
每个 beat 输入两个系数，所以 in_idx 每次加 2，最后到 256。

接着看输入写 bank。
coef_wea/web 表示 bank 写使能，
coef_addra/addrb 表示写入地址，
coef_dina/dinb 表示写入值。
这些代表点要和参考工程四个 COE 的 bank/addr/value 对上。
波形展示代表点，全量 256 项由 profile_alignment 目录下的 compare CSV 证明。

compute 阶段我看 top_NTT 的地址、switch、PE 输出，以及 twiddle ROM。
KEM 模式 twiddle 是 12-bit，DSA 模式 twiddle 是 23-bit。
KEM NTT 使用 KEM profile 的 NTT 区间，KEM INTT 使用 KEM profile 的 INTT 区间；
DSA NTT 使用 DSA profile 前半区间，DSA INTT 使用 DSA profile 后半区间。

最后看 write/readout。
有效输出必须满足 Ws_tvalid 和 Ws_tready 同时为 1。
每个输出 beat 有两个系数，所以 out_idx 每次加 2，最后到 256。

因此波形证明了流程和关键代表点；
全量正确性由 alignment_profile_summary.csv 和每个模式的 256/256 compare evidence 证明。
```

## 8. 常见错误

| 现象 | 原因 | 处理 |
|---|---|---|
| `Unknown option '-group'` | 当前 Vivado `add_wave` 不支持 `-group` | 本工程脚本使用 `add_wave -divider`，不要改回 `-group`。 |
| xsim 找不到 Tcl 文件 | 手动传入反斜杠路径被 Tcl 转义 | 用 `open_profile_wave.ps1`，不要手写 xsim Tcl 路径。 |
| DSA INTT 看不到 256 项输出 | 没用复制工程集成后的 `KAD_NTT_mem_write.v` | 先跑 `run_profile_alignment.ps1`，确认用的是 PROFILE_ALIGN 工程。 |
| KEM/DSA twiddle 看起来不对 | ROM profile 没切对 | 重新用 `open_profile_wave.ps1 -Mode ...`，它会自动切 profile。 |
| 波形里有些信号没出现 | 四个 testbench 层级/数组名不完全一样 | Tcl 是“存在才加入”，缺少某些 mode-specific 信号不代表核心验证失败。 |

