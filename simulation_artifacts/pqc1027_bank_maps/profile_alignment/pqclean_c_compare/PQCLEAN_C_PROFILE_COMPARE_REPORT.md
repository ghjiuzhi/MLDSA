# PQClean C Functional Alignment Report

## Scope

This report checks the copied ROM-profile RTL simulation outputs against the local PQClean C NTT/INTT models.

It distinguishes three things:

1. Raw RTL output order.
2. PQClean mathematical output order/domain.
3. Semantic one-to-one value mapping after the documented readout permutation and INTT scale normalization.

## Root Causes Found

### KEM INTT

Initial direct compare failed because PQClean `invntt()` returns coefficients multiplied by a fixed Montgomery-related scale.

Measured roundtrip:

```text
PQClean ML-KEM invntt(PQClean ML-KEM ntt(1..256)) = 2285 * (1..256) mod 3329
```

Correct comparison rule:

```text
expected = pqclean_invntt_output * inverse_mod(2285, 3329) mod 3329
```

After descaling, KEM INTT is the same 256 values as RTL output. Raw order still differs because RTL readout is permuted.

### DSA NTT

Initial direct compare failed at multiset 252/256.

Root cause:

```text
DSA NTT final readout duplicated bank1/bank3 addr0 values and missed bank1/bank3 addr30/62.
```

The compute-after bank already matched PQClean DSA NTT as a 256/256 multiset, so compute/ROM were not the failing layer.

Fix:

```text
PQC_PRJ_20251027/PQC_HW_ACC_IP_PROFILE_ALIGN/rtl/KAD_NTT/rtl/KAD_NTT_mem_write.v
```

For `KAD_Mode=0, Multi_Mode=1`, DSA NTT final readout now uses PQClean index order:

```text
beat even: bank0/bank2
beat odd : bank1/bank3
addr     : bit_reverse6(beat[6:1])
```

After this fix, DSA NTT matches PQClean C exactly 256/256.

### DSA INTT

Initial direct compare failed because the old DSA INTT test reused the raw DSA `1..256` COE bank source. That is valid as DSA NTT input, but it is not the correct source-of-truth for DSA INTT functionality.

PQClean `invntt_tomont()` expects NTT-domain input. Therefore DSA INTT must be tested with DSA NTT-domain input, not raw coefficient input.

New DSA INTT stimulus:

```text
PQC_PRJ_20251027/PQC_HW_ACC_IP_PROFILE_ALIGN/manual_xsim_4mode_alignment/dsa_intt/dsa_intt_stimulus.txt
```

Source:

```text
PQClean ML-DSA ntt(1..256), placed into the RTL DSA INTT write-bank layout.
```

Input bank evidence:

```text
simulation_artifacts/pqc1027_bank_maps/profile_alignment/dsa_intt/dsa_intt_input_precompute_bank_vs_pqclean_ntt_domain.csv
```

Result:

```text
PQC write-bank vs PQClean NTT-domain expected bank: PASS 256/256
```

PQClean DSA `invntt_tomont()` also returns a scaled domain:

```text
PQClean ML-DSA invntt_tomont(PQClean ML-DSA ntt(1..256)) = 4193792 * (1..256) mod 8380417
```

Correct comparison rule:

```text
expected = pqclean_invntt_tomont_output * inverse_mod(4193792, 8380417) mod 8380417
```

After descaling, DSA INTT matches RTL output as a 256/256 semantic value map. Raw order is a readout permutation.

## Files Changed

### RTL

```text
PQC_PRJ_20251027/PQC_HW_ACC_IP_PROFILE_ALIGN/rtl/KAD_NTT/rtl/KAD_NTT_mem_write.v
```

Purpose:

- Fix DSA NTT final readout.
- Preserve compute path and ROM profile structure.
- Scope is copied profile project only, not the original source project.

### Testbench

```text
PQC_PRJ_20251027/PQC_HW_ACC_IP_PROFILE_ALIGN/manual_xsim_4mode_alignment/dsa_intt/tb_KAD_NTT_Ctrl_compare_dsa_intt.v
```

Purpose:

- Allow DSA INTT to load `dsa_intt_stimulus.txt`.
- This enables a real PQClean NTT-domain INTT test instead of reusing raw DSA NTT input COE.

### PQClean Wrappers

```text
tools/pqclean_mlkem_ntt_cli.c
tools/pqclean_mldsa_ntt_cli.c
```

Purpose:

- Preserve signed input values when feeding PQClean C functions.
- Output remains canonical unsigned modulo-q for RTL comparison.

### Compare / Diagnosis Tools

```text
tools/compare_pqclean_profile_outputs.py
tools/diagnose_pqclean_alignment.py
```

Purpose:

- Generate PQClean semantic compare summary.
- Record exact, multiset, and value-map status.
- Apply documented INTT scale normalization.

## Final PQClean Compare Summary

Source CSV:

```text
simulation_artifacts/pqc1027_bank_maps/profile_alignment/pqclean_c_compare/pqclean_c_profile_compare_summary.csv
```

| Mode | Exact order | Multiset | Semantic value map | Result |
|---|---:|---:|---:|---|
| KEM NTT | FAIL 0/256 | PASS 256/256 | PASS 256/256 | PASS with readout permutation |
| KEM INTT | FAIL 0/256 | PASS 256/256 | PASS 256/256 | PASS after descaling by 2285 |
| DSA NTT | PASS 256/256 | PASS 256/256 | PASS 256/256 | exact PASS |
| DSA INTT | FAIL 0/256 | PASS 256/256 | PASS 256/256 | PASS after DSA NTT-domain stimulus and descaling by 4193792 |

## Current Defensible Claim

```text
Under the copied ROM-profile project:

KEM NTT  : PQClean semantic PASS 256/256.
KEM INTT : PQClean semantic PASS 256/256 after ML-KEM INTT scale normalization.
DSA NTT  : PQClean exact PASS 256/256 after readout fix.
DSA INTT : PQClean semantic PASS 256/256 using PQClean DSA NTT-domain input and ML-DSA INTT scale normalization.

The original source project was not modified.
Single-bitstream four-mode support is still not claimed; ROM profile switching remains required.
```
