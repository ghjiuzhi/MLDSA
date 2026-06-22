# ROM Profile Alignment Summary

Scope: same RTL template and same single rom_tw_INTT_NTT IP structure, verified under two ROM content profiles.

This does not claim one bitstream simultaneously supports all four modes.

| Mode | ROM profile | Status | Evidence |
|---|---|---|---|
| KEM NTT | KEM | PASS | E:\Project\MLDSA\simulation_artifacts\pqc1027_bank_maps\profile_alignment\kem_ntt\kem_ntt_final_summary.csv |
| KEM INTT | KEM | PASS | E:\Project\MLDSA\simulation_artifacts\pqc1027_bank_maps\profile_alignment\kem_intt\kem_intt_coe_input_final_summary.csv |
| DSA NTT | DSA | PASS | E:\Project\MLDSA\simulation_artifacts\pqc1027_bank_maps\profile_alignment\dsa_ntt\dsa_ntt_final_summary.csv |
| DSA INTT | DSA | PASS | E:\Project\MLDSA\simulation_artifacts\pqc1027_bank_maps\profile_alignment\dsa_intt\dsa_intt_final_summary.csv |
| single_bitstream_four_mode_support |  | not claimed | 512-depth ROM profile switch required |
| shared_rtl_template |  | claimed | E:\Project\MLDSA\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\rtl\KAD_NTT\rtl |
| shared_rom_ip_structure |  | claimed | E:\Project\MLDSA\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\PQC_HW_ACC_IP.gen\sources_1\ip\rom_tw_INTT_NTT |
| rom_content_profile_switch_required |  | yes | E:\Project\MLDSA\PQC_PRJ_20251027\PQC_HW_ACC_IP_PROFILE_ALIGN\profiles |
| KEM ROM profile synthesis | KEM | PASS | E:\Project\MLDSA\simulation_artifacts\pqc1027_bank_maps\profile_alignment\synthesis\kem_profile_synthesis_summary.csv |
| DSA ROM profile synthesis | DSA | not completed | run_profile_synthesis_checks.ps1 was provided; this run timed out before summary generation |
