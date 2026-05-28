# RO_TRNG Evidence Audit 20260527

Date: 2026-05-27  
Workspace: `E:\Project\MLDSA\RO_TRNG`  
Scope: audit whether the core `random1`, `random3`, `same_column`, `compact`, and `checker` paper/export results are backed by local raw UART captures plus scripts, not by prose-only documentation or manually filled tables.

## Audit Rule

This audit applies the requested strict rule:

- Documentation text alone is not evidence.
- A claim passes only when local raw data exist, SHA256 recomputation matches recorded hashes, the requested scripts rerun successfully, and the regenerated output table matches the current table.
- Export-only evidence is not enough if raw `.bin` or bitstreams are absent from the export snapshot.

## Repository And Evidence Presence

| Evidence type | Local status | Notes |
| --- | --- | --- |
| Raw UART TRNG captures | Present | `data\hardware\20260511_fpga1_board1\trng\*.bin`; 53 local `.bin` files in this directory. |
| Capture metadata | Present | `data\hardware\20260511_fpga1_board1\metadata\*.json`; 234 metadata JSON files. |
| SHA256 sidecars | Present | `*.bin.sha256.txt` next to TRNG captures. |
| Bitstreams | Present locally | e.g. `data\vivado_runs\fpga1_ro_trng_matrix\...\RO_TRNG_top.bit` and `data\vivado_runs\fpga1_ro_trng_sweep\...\RO_TRNG_top.bit`. |
| Vivado route reports/manifests | Present for target bitstreams | `manifest.txt` and `route_status.rpt` exist for the five formal target bitstreams checked. |
| Vivado log in target bitstream directories | Missing for the five formal target directories | `vivado.log` was not present beside the target `.bit`; root-level and other build logs exist but are not accepted here as per-run proof. |
| GitHub/export raw `.bin` | Missing | `..\RO_TRNG_github_export` contains 0 `.bin` files. |
| GitHub/export `.bit` | Missing | `..\RO_TRNG_github_export` contains 0 `.bit` files. |

## Commands Rerun

| Command | Result | Outputs |
| --- | --- | --- |
| `python scripts\analyze_fast_mode_results.py` | Success | `data\experiments\fast_mode\fast_mode_results_20260514.csv`, `data\experiments\fast_mode\fast_mode_results_20260514.md`, `doc\fast_mode_results_summary_20260514.md`; script reported `Rows: 76; statistical=56; case=20`. |
| `python scripts\make_paper_artifacts_20260514.py` | Success | `data\experiments\paper_artifacts_20260514\*`; script reported `tdc_pair_runs=12`, `strong_lock_windows=0`. |

Python version used: `Python 3.13.5`.

## Regenerated Table Comparison

Target table: `data\experiments\paper_artifacts_20260514\table_placement_trng_repeats.md`

| File | SHA256 after rerun | Comparison with pre-rerun version |
| --- | --- | --- |
| `data\experiments\paper_artifacts_20260514\table_placement_trng_repeats.md` | `C44CF326D14F05157CFF959DA7F85C35B825C445AA8FFB2C90447C2AF4E47A2E` | Identical |
| `data\experiments\paper_artifacts_20260514\table_placement_trng_repeats.csv` | `27AE0CFA3BFE4FC3762BCB145882A50FC2DC7ED982DE839E42E16A1C373E3746` | Identical |

Interpretation: the paper artifact table is reproducible from the local intermediate analysis tables using the requested script. This does not, by itself, prove that the intermediate per-run metrics were freshly recomputed from `.bin` in this audit, because the two requested scripts read existing CSV summaries.

## Raw File To Claim Mapping

### Claim: `random1` is the biased/low-entropy placement

Generated table rows:

- `random1 formal`: `p1_mean=0.337315512`, `bit_min_entropy_mean=0.593605945`, `runs_p_mean=0`, `byte_min_entropy_mean=4.80160868`
- `random1 repeat 5MiB`: `p1_mean=0.337669373`, `bit_min_entropy_mean=0.594376522`
- `random1 repeat 20MiB`: `p1_mean=0.338616818`, `bit_min_entropy_mean=0.596441735`

| Run | Raw file | Raw SHA256 | Metadata/Summary SHA256 match | Script chain |
| --- | --- | --- | --- | --- |
| `random1_run01` | `data\hardware\20260511_fpga1_board1\trng\random1_run01.bin` | `48D17BAA35460C4FE9142D38E7DAAD4EF1FE8538D74186658AEC02D73F99C4E2` | Yes | `analyze_trng_dataset.py` -> `summarize_trng_repeats.py` -> `make_fast_mode_figures.py` -> `make_paper_artifacts_20260514.py`; final two requested scripts rerun. |
| `random1_repeat02_5mib` | `data\hardware\20260511_fpga1_board1\trng\random1_repeat02_5mib.bin` | `FAC1A5CFCDA3A82ACEA1D8C3503F4CED49B6070FDCEF9F5C054B03CA92A3A470` | Yes | Same chain. |
| `random1_repeat03` | `data\hardware\20260511_fpga1_board1\trng\random1_repeat03.bin` | `0D02918F7803A7885F611E15566CDE14D531B2ADE0525231065884F7D0583BD2` | Yes | Same chain. |

Reproducibility status: **Pass for local raw identity and final artifact regeneration; partial for full raw-to-metric rerun**, because per-run raw analysis was not rerun by the requested two scripts.

### Claim: `random3` is the high-quality / near-ideal placement

Generated table rows:

- `random3 formal`: `p1_mean=0.499968565`, `bit_min_entropy_mean=0.999909299`, `runs_p_mean=0.18437283`, `byte_min_entropy_mean=7.9845501`
- `random3 repeat 5MiB`: `p1_mean=0.499971128`, `bit_min_entropy_mean=0.999916694`
- `random3 repeat 20MiB`: `p1_mean=0.499915069`, `bit_min_entropy_mean=0.999754963`

| Run | Raw file | Raw SHA256 | Metadata/Summary SHA256 match | Script chain |
| --- | --- | --- | --- | --- |
| `random3_run01` | `data\hardware\20260511_fpga1_board1\trng\random3_run01.bin` | `42BA7D7466E4D8F3303EF544585AE322938FD9D83341B7F6A5F58E1439848C7D` | Yes | `analyze_trng_dataset.py` -> `summarize_trng_repeats.py` -> `make_fast_mode_figures.py` -> `make_paper_artifacts_20260514.py`; final two requested scripts rerun. |
| `random3_repeat02_5mib` | `data\hardware\20260511_fpga1_board1\trng\random3_repeat02_5mib.bin` | `3DC7AE9DFC0E718F87E2E4F851061F6D1817CDD72C0D3FA0798F3357D536D359` | Yes | Same chain. |
| `random3_repeat03` | `data\hardware\20260511_fpga1_board1\trng\random3_repeat03.bin` | `25BB10AEB89CF743993498DEEA9606DF2EFF30CA40884710C3672CA9850A7DB4` | Yes | Same chain. |

Reproducibility status: **Pass for local raw identity and final artifact regeneration; partial for full raw-to-metric rerun**.

### Claim: `same_column` has near-ideal bit balance but fails/weakens on serial correlation style metrics

Generated table rows:

- `same_column formal`: `p1_mean=0.499930251`, `bit_min_entropy_mean=0.99979876`, `runs_p_mean=0`, `adjacent_equal_ratio_mean=0.505979735`, `byte_min_entropy_mean=7.86432277`
- `same_column repeat 5MiB`: `p1_mean=0.499835944`, `bit_min_entropy_mean=0.999526713`, `runs_p_mean=0`
- `same_column repeat 20MiB`: `p1_mean=0.49991914`, `bit_min_entropy_mean=0.999766707`, `runs_p_mean=0`

| Run | Raw file | Raw SHA256 | Metadata/Summary SHA256 match | Script chain |
| --- | --- | --- | --- | --- |
| `same_column_run01` | `data\hardware\20260511_fpga1_board1\trng\same_column_run01.bin` | `C7D7D252A804D8FF652BA76815FA59367ABE02BC7EEC39BFFB00FAA45D14E9E5` | Yes | `analyze_trng_dataset.py` -> `summarize_trng_repeats.py` -> `make_fast_mode_figures.py` -> `make_paper_artifacts_20260514.py`; final two requested scripts rerun. |
| `same_column_repeat02_5mib` | `data\hardware\20260511_fpga1_board1\trng\same_column_repeat02_5mib.bin` | `1EA95A632173BEE21F6E731B6F992F30E90E3C30356D6E87EDA0F014948E4787` | Yes | Same chain. |
| `same_column_repeat03_20mib` | `data\hardware\20260511_fpga1_board1\trng\same_column_repeat03_20mib.bin` | `4D4F4B8ACFC90CA5329BC710FFAF4CF9CC5A12F247FAFB4D4F102F89978E083A` | Yes | Same chain. |

Reproducibility status: **Pass for local raw identity and final artifact regeneration; partial for full raw-to-metric rerun**.

### Claim: `compact` is a high-quality / near-ideal placement

Generated table rows:

- `compact formal`: `p1_mean=0.499947906`, `bit_min_entropy_mean=0.999849695`, `runs_p_mean=0.263603273`, `byte_min_entropy_mean=7.97683476`
- `compact repeat 5MiB`: `p1_mean=0.500059223`, `bit_min_entropy_mean=0.999829128`
- `compact repeat 20MiB`: `p1_mean=0.49998951`, `bit_min_entropy_mean=0.999969731`

| Run | Raw file | Raw SHA256 | Metadata/Summary SHA256 match | Script chain |
| --- | --- | --- | --- | --- |
| `compact_run01` | `data\hardware\20260511_fpga1_board1\trng\compact_run01.bin` | `465A74CBD8EA45D543DA994FF2C4B4FD147A906B15CDEB460AA8A643BCB74716` | Yes | `analyze_trng_dataset.py` -> `summarize_trng_repeats.py` -> `make_fast_mode_figures.py` -> `make_paper_artifacts_20260514.py`; final two requested scripts rerun. |
| `compact_repeat02_5mib` | `data\hardware\20260511_fpga1_board1\trng\compact_repeat02_5mib.bin` | `EB601E16DC5E287778BD73AFD7D10DAE7ABA3BFD2A04937BF1117D28641AD917` | Yes | Same chain. |
| `compact_repeat03_20mib` | `data\hardware\20260511_fpga1_board1\trng\compact_repeat03_20mib.bin` | `F86DE00FB040877D86BE9AA8B5EBCB854C1736E64077A2C009F295344C803807` | Yes | Same chain. |

Reproducibility status: **Pass for local raw identity and final artifact regeneration; partial for full raw-to-metric rerun**. Evidence caveat: `compact_run01.json` does not record `bitstream_sha256`, although the bitstream file exists locally and recomputed bitstream SHA256 is `321463AC0F939C675B7CDCF2EA7112F51410D3299A11ADFAC9714F098B48BA3C`.

### Claim: `checker` is a high-quality / near-ideal placement

Generated table rows:

- `checker formal`: `p1_mean=0.499929237`, `bit_min_entropy_mean=0.999795837`, `runs_p_mean=0.149267368`, `byte_min_entropy_mean=7.97278511`
- `checker repeat 5MiB`: `p1_mean=0.499947119`, `bit_min_entropy_mean=0.999847425`
- `checker repeat 20MiB`: `p1_mean=0.499891073`, `bit_min_entropy_mean=0.999685736`

| Run | Raw file | Raw SHA256 | Metadata/Summary SHA256 match | Script chain |
| --- | --- | --- | --- | --- |
| `checker_run01` | `data\hardware\20260511_fpga1_board1\trng\checker_run01.bin` | `9AD7FB0641A2790C8FFAA9AA35CC2C4626CF9B765A0558588D681C36323DB3A1` | Yes | `analyze_trng_dataset.py` -> `summarize_trng_repeats.py` -> `make_fast_mode_figures.py` -> `make_paper_artifacts_20260514.py`; final two requested scripts rerun. |
| `checker_repeat02_5mib` | `data\hardware\20260511_fpga1_board1\trng\checker_repeat02_5mib.bin` | `240A92C1D92DD9783CA4D76A2B3544F752A41E2B8BF75E41EC79EF5226580692` | Yes | Same chain. |
| `checker_repeat03_20mib` | `data\hardware\20260511_fpga1_board1\trng\checker_repeat03_20mib.bin` | `8036BA5E92E81577C8D80BF5369E7F80CF9F2BBC0D5ABC638C906E83E4D861F2` | Yes | Same chain. |

Reproducibility status: **Pass for local raw identity and final artifact regeneration; partial for full raw-to-metric rerun**.

## Bitstream Evidence Checked

| Formal run | Bitstream | Metadata bitstream SHA256 | Recomputed bitstream SHA256 | Status |
| --- | --- | --- | --- | --- |
| `random1_run01` | `data\vivado_runs\fpga1_ro_trng_matrix\random_seed1_x36y35\seed_1\RO_TRNG_top.bit` | `D9EADAD39D560D1B89DC266ADB44A46D54823BE3D6D8CBD9AF2A57EE2994EF71` | `D9EADAD39D560D1B89DC266ADB44A46D54823BE3D6D8CBD9AF2A57EE2994EF71` | Pass |
| `random3_run01` | `data\vivado_runs\fpga1_ro_trng_matrix\random_seed3_x36y35\seed_1\RO_TRNG_top.bit` | `99C40437B792753247654B1AA4D46DCA7069C3A0F93CD07CA97F8486369AA239` | `99C40437B792753247654B1AA4D46DCA7069C3A0F93CD07CA97F8486369AA239` | Pass |
| `same_column_run01` | `data\vivado_runs\fpga1_ro_trng_matrix\same_column_pitch3_x44y35\seed_1\RO_TRNG_top.bit` | `A2705D5230E26F539713D8CDD4E29B4D637849CB30EA2E1AB124DD350E13DF62` | `A2705D5230E26F539713D8CDD4E29B4D637849CB30EA2E1AB124DD350E13DF62` | Pass |
| `compact_run01` | `data\vivado_runs\fpga1_ro_trng_sweep\ro_compact_x44y43\seed_1\RO_TRNG_top.bit` | Missing | `321463AC0F939C675B7CDCF2EA7112F51410D3299A11ADFAC9714F098B48BA3C` | Partial |
| `checker_run01` | `data\vivado_runs\fpga1_ro_trng_sweep\ro_checker_pitch3_x44y43\seed_1\RO_TRNG_top.bit` | `44E2AC842B24963629B7830DC92651F23449E1129E9C24D0D8CB6D26FC1C5560` | `44E2AC842B24963629B7830DC92651F23449E1129E9C24D0D8CB6D26FC1C5560` | Pass |

For all five target bitstream directories, `manifest.txt` and `route_status.rpt` were present. `vivado.log` was not present inside those target directories.

## Overall Reproducibility Verdict

| Claim group | Local raw `.bin` exists | SHA256 matches sidecar/metadata/summary | Requested scripts rerun | Paper table identical | Verdict |
| --- | --- | --- | --- | --- | --- |
| `random1` biased/low entropy | Yes | Yes | Yes | Yes | Pass for local final-table reproduction; partial for full raw-to-metric rerun |
| `random3` high quality | Yes | Yes | Yes | Yes | Pass for local final-table reproduction; partial for full raw-to-metric rerun |
| `same_column` bit balance but serial-correlation weakness | Yes | Yes | Yes | Yes | Pass for local final-table reproduction; partial for full raw-to-metric rerun |
| `compact` high quality | Yes | Yes | Yes | Yes | Pass for local final-table reproduction; partial due to missing metadata bitstream SHA256 and no raw-to-metric rerun |
| `checker` high quality | Yes | Yes | Yes | Yes | Pass for local final-table reproduction; partial for full raw-to-metric rerun |
| Export repository independently proves the results | No | Not applicable | Scripts may exist, but raw files absent | Tables exist | Fail as independent raw evidence package |

## Missing Evidence

1. `..\RO_TRNG_github_export` excludes raw `.bin` and `.bit` files, so the export snapshot alone cannot satisfy the requested raw-data reproducibility rule.
2. The requested rerun did not invoke `scripts\analyze_trng_dataset.py` on each raw `.bin`, nor `scripts\summarize_trng_repeats.py`, nor `scripts\make_fast_mode_figures.py`. Therefore this audit validates raw file identity and final artifact regeneration, but not a fresh end-to-end raw-to-paper-table rebuild.
3. `compact_run01` metadata lacks `bitstream_sha256`.
4. Target bitstream directories lack `vivado.log`; only `manifest.txt` and `route_status.rpt` were verified there.
5. Temperature fields in the five formal run metadata are blank, so PVT/thermal stability claims cannot be made from these metadata alone.
6. Multi-board or long-term stability evidence is not part of this verified chain.
7. Full SP800-90B certification or source-entropy claims are not established by this placement table.

## Conclusions That Cannot Be Written Into The Paper

The following conclusions should not be written as established facts from this audited evidence chain:

- "The GitHub/export repository independently reproduces the core results from raw data." It does not include raw `.bin` or `.bit`.
- "All results were freshly regenerated from raw UART captures in this audit." The requested scripts regenerated final aggregate artifacts from existing summaries; raw analyzers were not rerun here.
- "The compact result has complete bitstream hash provenance in capture metadata." Its capture metadata lacks `bitstream_sha256`.
- "These placements are certified TRNG entropy sources." The table is a fast-mode statistical comparison, not SP800-90B certification.
- "The behavior generalizes across boards, voltage, temperature, or time." The audited local chain is one board/dataset and metadata temperature fields are blank.
- "Near-perfect `p1` alone proves quality." The `same_column` rows show near-ideal bit balance but `runs_p=0` and elevated adjacent-equal ratio.

## Paper-Safe Wording

Based on this audit, the paper can conservatively state:

- On the local experiment machine, the core `random1`, `random3`, `same_column`, `compact`, and `checker` placement rows in `table_placement_trng_repeats.md` are backed by existing raw `.bin` captures whose recomputed SHA256 values match sidecars, metadata, and `trng_repeats_by_run.csv`.
- The requested paper artifact generation scripts rerun successfully and reproduce `table_placement_trng_repeats.md` byte-identically.
- The export repository preserves summaries, metadata, and SHA256 sidecars, but is not an independent raw-data reproduction package because raw captures and bitstreams are excluded.
