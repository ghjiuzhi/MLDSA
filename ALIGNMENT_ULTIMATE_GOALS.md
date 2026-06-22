# 三条新对齐线的终极 Goal

这份文档是给三个独立 Codex session 继续执行用的。它不是“一次性跑仿真”的任务说明，而是一个持续执行型终极 goal：没有达到和 KEM NTT 同等级的完整正确性证据之前，session 不应该把普通调试失败丢回给人，而要自己继续定位、修复、重跑、比较。

## 1. 总体终极 goal

把自己负责的对齐线做到和现有 KEM NTT 一样完整、正确、可归档：

- input/precompute bank 正确。
- compute-after bank 正确。
- final output/readout 正确。
- 256 项都能按明确语义一一对应。
- summary/evidence 能证明每层都是 `256/256 PASS`。
- 如果失败，session 必须自己继续读日志、定位第一失败层、修改自己专属目录内的 probe/compare/reference/testbench、重跑、再比较。
- 只有真正硬阻塞才允许停下来问人。

现有 KEM NTT 的标准是模板：不是“生成了文件”就算完成，而是 input、compute、output/readout 都有可归档的 `256/256 PASS` 证据。

## 2. 可以直接粘贴给每个 session 的总 prompt

```text
你的终极 goal：

你负责的这条对齐线必须做到和现有 KEM NTT 一样完整、正确、可归档。也就是说，在任务没有达到最终 PASS 之前，不要只把失败结果发给我让我手动调试；你要自己继续分析原因、决定下一步、在自己的专属目录内修改、重跑仿真、重做 compare，直到完成或遇到真正无法绕过的硬阻塞。

最终完成标准：

1. input/precompute bank 对齐：
   - PQC 输入写入 bank/addr/value 必须和 reference/golden 一一对应。
   - 要有 256/256 PASS 的 evidence。

2. compute-after bank 对齐：
   - compute 完成后的 bank/addr/value 必须和 reference/golden 一一对应。
   - 不是只看数值范围，也不是只看部分样本。
   - 要有 256/256 PASS 的 evidence。

3. final output/readout 对齐：
   - PQC final output 的 256 个值必须和 reference/golden 正确对应。
   - 如果 RTL readout 顺序和 reference 顺序不同，你必须建立明确的 reorder/map 规则，并证明 reorder 后 256/256 一一对应。
   - 不能只停在 multiset 相同；multiset 只能作为辅助证明。最终需要说明每个输出值对应 reference 的哪个 index/bank/addr。

4. 最终 summary 必须清楚写出：
   - input/precompute: PASS 256/256
   - compute-after: PASS 256/256
   - final output/readout: PASS 256/256
   - 如果某层暂时失败，必须继续定位并修复，不要把一次 FAIL 当作最终结果。

5. 你必须自己循环执行：
   - 读 summary/log/trace
   - 找第一失败层
   - 找第一处 mismatch
   - 判断根因类别
   - 修改自己专属目录内的 testbench/reference/compare/probe
   - 重跑 Vivado/xsim
   - 重跑 compare
   - 更新 final summary
   - 重复直到 PASS

6. 只有以下情况才允许停下来问我：
   - Vivado/license/系统路径不可用，并且 alignment_env.ps1 已确认无误后仍无法运行
   - 必须修改公共 RTL 或 KEM NTT 已通过目录
   - reference/golden 本身存在多个互相矛盾的定义，无法从仓库判断应该采用哪个
   - 连续定位后证明问题属于设计 RTL 功能缺陷，且需要我决定是否允许改 RTL

7. 不允许修改或覆盖：
   - PQC_PRJ_20251027/PQC_HW_ACC_IP/manual_xsim_iter1
   - simulation_artifacts/pqc1027_bank_maps/iter10_select_d2
   - simulation_artifacts/pqc1027_bank_maps/iter5_bank64_latency_match_ml
   - tools/add_kad_ntt_waves.tcl
   - 现有 KEM NTT summary/evidence

8. 你只能写自己的专属目录：
   - 自己的 manual_xsim_* 目录
   - 自己的 *_alignment 目录

9. 最终回复必须是归档式结论：
   - 修改了哪些文件
   - 生成了哪些 evidence
   - 三层比较是否全部 PASS
   - 256 项如何一一对应
   - 如果还没有 PASS，必须说明为什么已经构成真正硬阻塞，而不是普通调试失败
```

## 3. KEM INTT 专属终极 goal

```text
你负责 KEM INTT。

模式：
KAD_Mode = 1
Multi_Mode = 0

共享 Vivado 配置：
E:\Project\MLDSA\alignment_env.ps1

只允许写：
E:\Project\MLDSA\PQC_PRJ_20251027\PQC_HW_ACC_IP\manual_xsim_kem_intt
E:\Project\MLDSA\simulation_artifacts\pqc1027_bank_maps\kem_intt_alignment

你的终极目标是让 KEM INTT 达到和 KEM NTT 同等级的完整 PASS：
input/precompute 256/256 PASS，
compute-after 256/256 PASS，
final output/readout 256/256 PASS，
并且 final output 不能只停在 multiset，要说明 256 项和 reference 的一一对应关系。

在没完成之前，你要自己持续 debug、修改自己目录内的 probe/compare/reference/testbench、重跑、再比较。

最终必须产出：
E:\Project\MLDSA\simulation_artifacts\pqc1027_bank_maps\kem_intt_alignment\kem_intt_final_summary.csv

最终 summary 至少包含：
check,status,matches,total,fail_layer,evidence
input_precompute_bank_compare,PASS,256,256,,
compute_after_bank_compare,PASS,256,256,,
final_output_readout_compare,PASS,256,256,,
final_output_multiset_compare,PASS,256,256,,
```

## 4. DSA NTT 专属终极 goal

```text
你负责 DSA NTT。

模式：
KAD_Mode = 0
Multi_Mode = 1

共享 Vivado 配置：
E:\Project\MLDSA\alignment_env.ps1

只允许写：
E:\Project\MLDSA\PQC_PRJ_20251027\PQC_HW_ACC_IP\manual_xsim_dsa_ntt
E:\Project\MLDSA\simulation_artifacts\pqc1027_bank_maps\dsa_ntt_alignment

你的终极目标是让 DSA NTT 达到和 KEM NTT 同等级的完整 PASS：
input/precompute 256/256 PASS，
compute-after 256/256 PASS，
final output/readout 256/256 PASS。

DSA 必须按 q=8380417 和 23-bit 数据路径处理，不能套用 KEM 的 12-bit/3329 规则。

当前如果 compute/final 失败，你要继续自己定位：
是 mode 没切进去、twiddle 不对、modulus/reduction 不对、bank schedule 不对、reference 不对，还是 readout mapping 不对。
不要把 compute FAIL 直接作为最终结果。

最终必须产出：
E:\Project\MLDSA\simulation_artifacts\pqc1027_bank_maps\dsa_ntt_alignment\dsa_ntt_final_summary.csv

最终 summary 至少包含：
check,status,matches,total,fail_layer,evidence
input_precompute_bank_compare,PASS,256,256,,
compute_after_bank_compare,PASS,256,256,,
final_output_readout_compare,PASS,256,256,,
final_output_multiset_compare,PASS,256,256,,
```

## 5. DSA INTT 专属终极 goal

```text
你负责 DSA INTT。

模式：
KAD_Mode = 0
Multi_Mode = 0

共享 Vivado 配置：
E:\Project\MLDSA\alignment_env.ps1

只允许写：
E:\Project\MLDSA\PQC_PRJ_20251027\PQC_HW_ACC_IP\manual_xsim_dsa_intt
E:\Project\MLDSA\simulation_artifacts\pqc1027_bank_maps\dsa_intt_alignment

你的终极目标是让 DSA INTT 达到和 KEM NTT 同等级的完整 PASS：
input/precompute 256/256 PASS，
compute-after 256/256 PASS，
final output/readout 256/256 PASS。

DSA 必须按 q=8380417 和 23-bit 数据路径处理。

如果当前缺 simulation evidence，你要先自己修通 Vivado/xsim runner，再继续做三层 compare。
不能停在“缺文件”或“runner failed”；要继续定位为什么缺文件、修 runner、重跑。

最终必须产出：
E:\Project\MLDSA\simulation_artifacts\pqc1027_bank_maps\dsa_intt_alignment\dsa_intt_final_summary.csv

最终 summary 至少包含：
check,status,matches,total,fail_layer,evidence
input_precompute_bank_compare,PASS,256,256,,
compute_after_bank_compare,PASS,256,256,,
final_output_readout_compare,PASS,256,256,,
final_output_multiset_compare,PASS,256,256,,
```

## 6. 最终归档标准

每个 session 最后必须交付自己的 final summary：

```text
simulation_artifacts/pqc1027_bank_maps/kem_intt_alignment/kem_intt_final_summary.csv
simulation_artifacts/pqc1027_bank_maps/dsa_ntt_alignment/dsa_ntt_final_summary.csv
simulation_artifacts/pqc1027_bank_maps/dsa_intt_alignment/dsa_intt_final_summary.csv
```

每个 summary 至少包含：

```text
check,status,matches,total,fail_layer,evidence
input_precompute_bank_compare,PASS,256,256,,
compute_after_bank_compare,PASS,256,256,,
final_output_readout_compare,PASS,256,256,,
final_output_multiset_compare,PASS,256,256,,
```

如果 final output 顺序和 reference 不一样，必须额外交付 reorder/mapping evidence，说明每个 PQC output index 对应哪个 reference index/bank/addr。

## 7. 硬阻塞判定

普通 FAIL 不是硬阻塞。下面这些才算可以停下来请人决策：

- Vivado/license/系统路径不可用，并且 `alignment_env.ps1` 已确认无误后仍无法运行。
- 要达到 PASS 必须修改公共 RTL。
- 要达到 PASS 必须修改 KEM NTT 已通过目录。
- reference/golden 有多个互相矛盾的定义，仓库内无法判断该用哪个。
- 已经定位到设计 RTL 功能缺陷，需要人决定是否允许改 RTL。

除此之外，session 应该继续自己推进，不要把调试过程拆成一步一步让人手动指挥。

## 8. COE 一一对应硬要求

这一节是三条新对齐线的共同硬要求。`testbench_sequential_1_to_256` 可以作为 raw stimulus，但它不是最终 input/precompute bank 对齐 evidence。最终必须证明：PQC 写 bank 后的 `bank/addr/value` 和对应参考工程四个 COE 逐项一致。

也就是说，必须分开记录两件事：

```text
raw_stimulus_source = testbench_sequential_1_to_256
expected_bank_source = reference_project_*_bank_group_0_to_3_coe
```

正确口径是：

```text
raw stimulus 是喂给 PQC testbench 的线性输入流。
expected bank source 是参考工程 COE 中已经排好 bank/addr 的 256 项输入。
最终 input/precompute bank compare 必须比较 PQC 实际写入 bank 后的 bank/addr/value 和这四个 COE 的 bank/addr/value。
```

如果 compare 只从 `1..256` 自己推导 expected bank，而没有引用对应参考工程四个 COE，不能算最终完成。如果 final summary 或 notes 只写了 `stimulus_source=testbench_sequential_1_to_256`，但没有写 `expected_bank_source=reference_project_*_bank_group_0_to_3_coe`，也不能算最终完成。

### KEM INTT 的 COE source of truth

KEM INTT 的 input/precompute expected bank 必须来自参考工程 KEM INTT 的四个 COE：

```text
E:\Project\MLDSA\ML_KAD_NTT_vvv\project_1\scr\coe\KEM\KEM_Bank_group_intt_0.coe
E:\Project\MLDSA\ML_KAD_NTT_vvv\project_1\scr\coe\KEM\KEM_Bank_group_intt_1.coe
E:\Project\MLDSA\ML_KAD_NTT_vvv\project_1\scr\coe\KEM\KEM_Bank_group_intt_2.coe
E:\Project\MLDSA\ML_KAD_NTT_vvv\project_1\scr\coe\KEM\KEM_Bank_group_intt_3.coe
```

KEM INTT session 必须生成 COE 对齐 evidence，证明：

```text
PQC bank0 addr0..63 == KEM_Bank_group_intt_0.coe addr0..63
PQC bank1 addr0..63 == KEM_Bank_group_intt_1.coe addr0..63
PQC bank2 addr0..63 == KEM_Bank_group_intt_2.coe addr0..63
PQC bank3 addr0..63 == KEM_Bank_group_intt_3.coe addr0..63
```

final summary 或 notes 至少要写明：

```text
raw_stimulus_source = testbench_sequential_1_to_256 或当前 KEM INTT testbench 输入
expected_bank_source = reference_project_kem_intt_bank_group_0_to_3_coe
input_precompute_bank_vs_reference_coe = PASS 256/256
```

### DSA NTT 的 COE source of truth

DSA NTT 的 raw stimulus 可以继续是 `testbench_sequential_1_to_256`。但这四个 DSA COE 是 `1..256` 在参考工程中的 bank 排列，不是另一套随机输入。最终 input/precompute expected bank 必须来自：

```text
E:\Project\MLDSA\ML_KAD_NTT_vvv\project_1\scr\coe\DSA\DSA_Bank_group_0.coe
E:\Project\MLDSA\ML_KAD_NTT_vvv\project_1\scr\coe\DSA\DSA_Bank_group_1.coe
E:\Project\MLDSA\ML_KAD_NTT_vvv\project_1\scr\coe\DSA\DSA_Bank_group_2.coe
E:\Project\MLDSA\ML_KAD_NTT_vvv\project_1\scr\coe\DSA\DSA_Bank_group_3.coe
```

DSA NTT session 必须生成 COE 对齐 evidence，证明：

```text
PQC bank0 addr0..63 == DSA_Bank_group_0.coe addr0..63
PQC bank1 addr0..63 == DSA_Bank_group_1.coe addr0..63
PQC bank2 addr0..63 == DSA_Bank_group_2.coe addr0..63
PQC bank3 addr0..63 == DSA_Bank_group_3.coe addr0..63
```

final summary 或 notes 至少要写明：

```text
raw_stimulus_source = testbench_sequential_1_to_256
expected_bank_source = reference_project_dsa_bank_group_0_to_3_coe
input_precompute_bank_vs_reference_coe = PASS 256/256
```

如果 DSA NTT summary 只写 `stimulus_source=testbench_sequential_1_to_256`，但没有 `expected_bank_source=reference_project_dsa_bank_group_0_to_3_coe` 和 COE 逐项对齐 evidence，则不能算最终完成。

### DSA INTT 的 COE source of truth

DSA INTT 的 raw stimulus 可以继续是 `testbench_sequential_1_to_256` 或该模式 testbench 当前输入。默认 input/precompute expected bank 必须和参考工程 DSA bank COE 对齐：

```text
E:\Project\MLDSA\ML_KAD_NTT_vvv\project_1\scr\coe\DSA\DSA_Bank_group_0.coe
E:\Project\MLDSA\ML_KAD_NTT_vvv\project_1\scr\coe\DSA\DSA_Bank_group_1.coe
E:\Project\MLDSA\ML_KAD_NTT_vvv\project_1\scr\coe\DSA\DSA_Bank_group_2.coe
E:\Project\MLDSA\ML_KAD_NTT_vvv\project_1\scr\coe\DSA\DSA_Bank_group_3.coe
```

如果 DSA INTT session 在仓库内确认存在 DSA INTT 专用输入 COE，则必须改用该专用 COE，并在 notes 中记录实际采用路径。否则默认采用上述四个 DSA COE 作为写 bank 对齐的 source of truth。

DSA INTT session 必须生成 COE 对齐 evidence，证明：

```text
PQC bank0 addr0..63 == selected_DSA_INTT_or_DSA_Bank_group_0.coe addr0..63
PQC bank1 addr0..63 == selected_DSA_INTT_or_DSA_Bank_group_1.coe addr0..63
PQC bank2 addr0..63 == selected_DSA_INTT_or_DSA_Bank_group_2.coe addr0..63
PQC bank3 addr0..63 == selected_DSA_INTT_or_DSA_Bank_group_3.coe addr0..63
```

final summary 或 notes 至少要写明：

```text
raw_stimulus_source = testbench_sequential_1_to_256 或当前 DSA INTT testbench 输入
expected_bank_source = reference_project_dsa_bank_group_0_to_3_coe 或 discovered_dsa_intt_specific_coe
input_precompute_bank_vs_reference_coe = PASS 256/256
```

## 9. Assumptions

- KEM NTT 已经完成，不重做。
- 三条新线必须保护 KEM NTT 目录。
- multiset 只能作为辅助证明；终极目标是 256 项语义上一一对应。
- session 可以自己持续 debug，但只能改自己的专属目录。
