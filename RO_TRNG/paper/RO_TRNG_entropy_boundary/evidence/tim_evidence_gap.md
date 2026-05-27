# TIM Evidence Gap

| Paper need | Current evidence | Gap | Action before TIM submission |
| --- | --- | --- | --- |
| Clear TIM positioning | `venue/target_venue.md`; `notes/tim_paper_positioning.md` | Need final title/abstract framing after evidence tables settle. | Keep manuscript framed as measurement-driven characterization and TDC-assisted diagnosis. |
| Placement sensitivity | Placement repeat table and claims-vs-evidence artifacts exist. | Need final figure/table selection and checked generation commands. | Use measured placement table; do not generalize beyond recorded setup. |
| Restart and warmup boundary | Formal-size restart/warmup summaries exist for current setup. | Need concise table and careful wording around pass/fail meaning. | Say restart/warmup behavior was observed under the measured auto-stream protocol; avoid certification language. |
| TDC diagnostic evidence | Pairwise TDC, clean reset-aligned TDC, and code-density calibration status exist. | TDC calibration is not enough for full ps-level jitter metrology. | Use TDC as a diagnostic constraint on mechanism; avoid absolute ps-level jitter claims. |
| Sampler-side causality | Sample-RO forward-fail and reverse-repair counterfactuals exist. | Still single-board and limited to specific sampler designs. | Present as strongest causal evidence for current setup; list sample RO, routing, registers, and nearby logic as boundary candidates. |
| Reduced-XOR mechanism | Reduced-XOR counterfactual artifacts exist. | Needs careful linkage to sampler-vector boundary without overgeneralization. | Use as mechanism support that final quality depends on structured sampler-vector cancellation. |
| Multi-board generalization | Not established in current evidence. | No board-to-board replication. | Keep as limitation; add multi-board experiment before claiming general FPGA behavior. |
| PVT robustness | XADC after-only temperature/voltage metadata exists for some runs. | No systematic voltage/temperature sweep. | Keep PVT as future work; do not claim robustness. |
| Placement-aware design rule | Evidence identifies sensitive sampler-side placement effects. | No validated predictive placement rule yet. | For TVLSI path, develop and validate a placement-aware rule with held-out placements. |
| SP800-90B certification | Formal-size restart and non-IID evidence exist. | Complete certification package, health-test integration, conditioning boundary, and documentation are incomplete. | Use certification as future JCEN/security path, not current TIM claim. |
| Literature and citations | Related-work planning exists. | Final BibTeX/citation verification is still needed. | Verify `refs/references.bib` before writing final related work. |

## Future Evidence For Other Venues

TCAS-II: strengthen the mechanistic compactness. Add a sharper circuit-level explanation for why sampler-side placement reshapes the passband, and compress the evidence to the smallest convincing set.

TVLSI: add multi-board/PVT measurements, resource/timing/power tables, routed implementation constraints, and a placement-aware design rule that predicts or prevents the observed failure.

JCEN: add entropy-source modeling, health-test and conditioning boundaries, complete SP800-90B-style documentation, and a security-focused interpretation of restart/fixed-position bias.
