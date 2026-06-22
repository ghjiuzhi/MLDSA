# Profile 四模式集成改动说明

本文说明 `PQC_HW_ACC_IP_PROFILE_ALIGN` 做了什么、为什么这么改、怎么验证。目标是让零基础读者能区分：

- 哪些是源工程原有结构。
- 哪些是复制工程里的集成改动。
- 哪些是验证脚本和 evidence。
- 哪些结论可以声称，哪些不能声称。

## 1. 总体结论

本复制工程实现的是：

```text
同一 RTL 模板
+ 同一个 rom_tw_INTT_NTT ROM IP 结构
+ 两套 ROM content profile
= 四种模式功能验证通过
```

四种模式：

| 模式 | KAD_Mode | Multi_Mode | ROM profile | 功能验证 |
|---|---:|---:|---|---|
| KEM NTT | 1 | 1 | KEM | PASS |
| KEM INTT | 1 | 0 | KEM | PASS |
| DSA NTT | 0 | 1 | DSA | PASS |
| DSA INTT | 0 | 0 | DSA | PASS |

不声称：

```text
一个 bitstream 同时支持 KEM NTT、KEM INTT、DSA NTT、DSA INTT。
```

原因是当前保留单 ROM 深度，不新增 ROM，不扩 ROM。KEM 和 DSA 的 twiddle 内容不能同时完整装入同一份 ROM 初始化内容，所以需要 ROM profile 切换。

## 2. 为什么要复制工程

源工程：

`E:\Project\MLDSA\PQC_PRJ_20251027\PQC_HW_ACC_IP`

复制工程：

`E:\Project\MLDSA\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN`

这样做的目的：

1. 不破坏你正在手动看 KEM NTT 波形的源工程。
2. 不覆盖已完成的 KEM NTT evidence。
3. 可以把 KEM INTT、DSA NTT、DSA INTT 的修复集中到复制工程里验证。
4. 可以明确区分“原工程状态”和“profile 集成验证状态”。

## 3. ROM 方案怎么改

保留：

- 一个 `rom_tw_INTT_NTT`。
- 一个 ALU。
- 一条 compute 路径。
- `rom_tw.v` 里继续通过 `KAD_Mode/Multi_Mode` 选择地址和 twiddle 解释方式。

没有做：

- 没有新增第二个 ROM。
- 没有把 ROM 深度扩成 1024。
- 没有声称一个 ROM 初始化文件同时覆盖 KEM 和 DSA 全部 twiddle。

新增 ROM profile：

| Profile | 文件 | 来源 | 用途 |
|---|---|---|---|
| KEM | `profiles/kem/rom_tw_INTT_NTT.mif` | 当前 KEM MIF | KEM NTT + KEM INTT |
| DSA | `profiles/dsa/rom_tw_INTT_NTT.mif` | `DSA_mont_row.coe` 转 MIF | DSA NTT + DSA INTT |

生成脚本：

`E:\Project\MLDSA\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\tools\generate_rom_profiles.py`

切换脚本：

```text
E:\Project\MLDSA\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\use_kem_rom_profile.ps1
E:\Project\MLDSA\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\use_dsa_rom_profile.ps1
```

切换脚本会把对应 profile 的 MIF 复制到复制工程内 Vivado/xsim 会读取的位置，包括：

- `PQC_HW_ACC_IP.ip_user_files\mem_init_files\rom_tw_INTT_NTT.mif`
- `PQC_HW_ACC_IP.gen\sources_1\ip\rom_tw_INTT_NTT\rom_tw_INTT_NTT.mif`
- `PQC_HW_ACC_IP.gen\sources_1\ip\rom_tw_INTT_NTT\sim\rom_tw_INTT_NTT.mif`
- `PQC_HW_ACC_IP.sim\sim_1\behav\xsim\rom_tw_INTT_NTT.mif`
- `manual_xsim_4mode_alignment\rom_tw_INTT_NTT.mif`

## 4. RTL 改了什么

### 4.1 `top_NTT.v`

文件：

`E:\Project\MLDSA\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\rtl\KAD_NTT\rtl\top_NTT.v`

目的：

让 compute bank 数据路径保持 23-bit，避免 DSA 数据被 KEM 的 12-bit 路径截断。

核心变化：

```text
coef_dina_bram*
coef_doutb_bram*
```

相关 bank compute 端口从 12-bit 语义扩展/保持为 23-bit 语义。

为什么需要：

- KEM 模数是 3329，12-bit 足够。
- DSA 模数是 8380417，需要 23-bit。
- 如果 compute 阶段仍按 12-bit 看 DSA 数据，DSA NTT/INTT 的 compute-after bank 会错。

### 4.2 `KAD_NTT_mem_write.v`

文件：

`E:\Project\MLDSA\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\rtl\KAD_NTT\rtl\KAD_NTT_mem_write.v`

目的：

修 INTT readout 计数窗口，保证 KEM INTT 和 DSA INTT 最终输出完整 256 项。

核心逻辑：

```verilog
assign Ws_tvalid =
    (Multi_Mode && cnt_128_ntt >= 8'd3 && cnt_128_ntt < 8'd131) |
    (!Multi_Mode && cnt_128 >= 8'd3 && cnt_128 < 8'd131);
```

含义：

- NTT 使用 `cnt_128_ntt` 作为输出窗口。
- INTT 使用 `cnt_128` 作为输出窗口。
- 有效窗口是 3..130，共 128 个 beat。
- 每个 beat 输出两个系数，所以 128 x 2 = 256 项。

为什么需要：

之前 INTT readout 容易少输出或窗口提前结束。修正后 KEM INTT/DSA INTT 都能捕获 256 项。

## 5. 验证目录怎么组织

统一 manual xsim 目录：

`E:\Project\MLDSA\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\manual_xsim_4mode_alignment`

四个子目录：

| 子目录 | 模式 |
|---|---|
| `kem_ntt` | KEM NTT |
| `kem_intt` | KEM INTT |
| `dsa_ntt` | DSA NTT |
| `dsa_intt` | DSA INTT |

统一 runner：

`E:\Project\MLDSA\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\manual_xsim_4mode_alignment\run_profile_alignment.ps1`

它按顺序做：

1. 切 KEM profile。
2. 准备 KEM INTT COE stimulus/reference。
3. 跑 KEM NTT xsim。
4. 比较 KEM NTT。
5. 跑 KEM INTT xsim。
6. 比较 KEM INTT。
7. 切 DSA profile。
8. 跑 DSA NTT xsim。
9. 跑 DSA NTT bank reference xsim。
10. 比较 DSA NTT。
11. 跑 DSA INTT xsim。
12. 比较 DSA INTT。
13. 生成统一 summary。

## 6. 全量 evidence 在哪里

统一 summary：

```text
E:\Project\MLDSA\simulation_artifacts\pqc1027_bank_maps\profile_alignment\alignment_profile_summary.csv
E:\Project\MLDSA\simulation_artifacts\pqc1027_bank_maps\profile_alignment\alignment_profile_summary.md
```

四模式 final summary：

| 模式 | final summary |
|---|---|
| KEM NTT | `profile_alignment\kem_ntt\kem_ntt_final_summary.csv` |
| KEM INTT | `profile_alignment\kem_intt\kem_intt_coe_input_final_summary.csv` |
| DSA NTT | `profile_alignment\dsa_ntt\dsa_ntt_final_summary.csv` |
| DSA INTT | `profile_alignment\dsa_intt\dsa_intt_final_summary.csv` |

当前功能验证结果：

```text
KEM NTT:  PASS
KEM INTT: PASS
DSA NTT:  PASS
DSA INTT: PASS
```

## 7. 每层验证标准是什么

每个模式至少看三层：

### 7.1 input/precompute bank

证明：

PQC 写 bank 后的 `bank/addr/value` 和对应参考工程 COE 一一对应。

注意：

raw input 不等于最终 bank 证明。最终必须看写 bank 后的 bank 排列。

COE source：

| 模式 | expected bank source |
|---|---|
| KEM NTT | `ML_KAD_NTT_vvv\project_1\scr\coe\KEM\KEM_Bank_group_0..3.coe` |
| KEM INTT | `ML_KAD_NTT_vvv\project_1\scr\coe\KEM\KEM_Bank_group_intt_0..3.coe` |
| DSA NTT | `ML_KAD_NTT_vvv\project_1\scr\coe\DSA\DSA_Bank_group_0..3.coe` |
| DSA INTT | `ML_KAD_NTT_vvv\project_1\scr\coe\DSA\DSA_Bank_group_0..3.coe` |

### 7.2 compute-after bank

证明：

compute 完成后的 bank 内容和对应 reference 一致。

这证明 ALU/twiddle/bank schedule 在该模式下可产生正确中间结果。

### 7.3 final output/readout

证明：

最终输出捕获 256 项，并和 reference 对齐。

KEM INTT、DSA NTT、DSA INTT 都有 readout map 形式的一一对应 evidence。KEM NTT 当前沿用既有完成口径：compute bank 精确对齐，final output 以 multiset 对齐证明输出值全集正确。

## 8. 波形脚本改了什么

波形入口：

`E:\Project\MLDSA\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\open_profile_wave.ps1`

新增能力：

1. 支持四种模式：
   - `kem_ntt`
   - `kem_intt`
   - `dsa_ntt`
   - `dsa_intt`
2. 自动切 ROM profile。
3. 自动把 profile MIF 放到对应 xsim 工作目录。
4. 支持 `-RunTime` 参数。
5. 支持 `-RebuildSnapshots` 参数。
6. 设置环境变量给 Tcl：
   - `KAD_WAVE_MODE`
   - `KAD_WAVE_PROFILE`
   - `KAD_WAVE_RUNTIME`

波形 Tcl：

`E:\Project\MLDSA\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\tools\profile_wave_setup.tcl`

新增 12 个阶段 divider：

```text
00 PROFILE AND MODE
01 TOP FSM: read -> compute -> write
02 INPUT AXI HANDSHAKE
03 INPUT WRITE BANK SCHEDULER
04 COE ALIGNMENT EVIDENCE HOOKS
05 COMPUTE CONTROL AND ADDRESS
06 TWIDDLE ROM PROFILE
07 COMPUTE BANK READ VALUES
08 COMPUTE BANK WRITE VALUES
09 READOUT SCHEDULER
10 READOUT BANK ADDRESS
11 OUTPUT AXI HANDSHAKE
12 MODE SPECIFIC OUTPUT CHECK
```

为什么用 divider：

Vivado 2023.2 当前 `add_wave` 命令不支持你之前尝试的 `-group` 参数，会报：

```text
ERROR: [Common 17-170] Unknown option '-group'
```

所以这里用 `add_wave -divider` 做分组。视觉上仍然是按阶段分块。

## 9. 怎么复现功能验证

完整复现：

```powershell
cd E:\Project\MLDSA
.\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\manual_xsim_4mode_alignment\run_profile_alignment.ps1
```

看总表：

```powershell
Get-Content .\simulation_artifacts\pqc1027_bank_maps\profile_alignment\alignment_profile_summary.csv
```

打开波形：

```powershell
.\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\open_profile_wave.ps1 -Mode kem_ntt  -RunTime "10us"
.\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\open_profile_wave.ps1 -Mode kem_intt -RunTime "10us"
.\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\open_profile_wave.ps1 -Mode dsa_ntt  -RunTime "10us"
.\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\open_profile_wave.ps1 -Mode dsa_intt -RunTime "10us"
```

## 10. synthesis 状态

已提供 synthesis 检查脚本：

`E:\Project\MLDSA\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\run_profile_synthesis_checks.ps1`

本轮实际执行时，外层命令 10 分钟超时，没有生成 synthesis summary。因此当前可以声称：

```text
四模式 xsim 功能验证 PASS。
```

不能声称：

```text
KEM/DSA profile synthesis 已 PASS。
```

summary 中已记录：

```text
KEM ROM profile synthesis: not completed
DSA ROM profile synthesis: not completed
```

## 11. 给其它会话复现的 prompt

如果你要让另一个 Codex session 复查这个复制工程，可以直接粘贴：

```text
你只检查复制工程：
E:\Project\MLDSA\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN

不要修改源工程：
E:\Project\MLDSA\PQC_PRJ_20251027\PQC_HW_ACC_IP

任务：
1. 读取 PROFILE_ALIGNMENT_IMPLEMENTATION_NOTES.md 和 PROFILE_WAVEFORM_FOUR_MODE_GUIDE.md。
2. 执行：
   E:\Project\MLDSA\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\manual_xsim_4mode_alignment\run_profile_alignment.ps1
3. 检查：
   E:\Project\MLDSA\simulation_artifacts\pqc1027_bank_maps\profile_alignment\alignment_profile_summary.csv
4. 确认四个功能模式：
   KEM NTT、KEM INTT、DSA NTT、DSA INTT 都是 PASS。
5. 不要声称 single bitstream four mode support。
   正确口径是 same RTL template + shared ROM IP structure + two ROM profiles.
6. 如果打开波形，使用：
   open_profile_wave.ps1 -Mode kem_ntt
   open_profile_wave.ps1 -Mode kem_intt
   open_profile_wave.ps1 -Mode dsa_ntt
   open_profile_wave.ps1 -Mode dsa_intt
```

