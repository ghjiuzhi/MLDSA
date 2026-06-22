# DSA NTT manual xsim

Target mode: `KAD_Mode=0`, `Multi_Mode=1`.

This directory is an isolated derivative of `manual_xsim_iter1`. It keeps copied testbench/project files local and emits only `dsa_ntt_*` evidence files.

Run:

```powershell
.\run_dsa_ntt_xsim.ps1
```

Then run the artifact comparison script:

```powershell
python E:\Project\MLDSA\simulation_artifacts\pqc1027_bank_maps\dsa_ntt_alignment\dsa_ntt_reference_and_compare.py
```
