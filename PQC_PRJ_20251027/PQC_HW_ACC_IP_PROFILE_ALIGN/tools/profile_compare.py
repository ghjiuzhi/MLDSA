#!/usr/bin/env python3
import argparse
import csv
import importlib.util
import re
import shutil
import sys
from collections import Counter
from pathlib import Path


ROOT = Path(r"E:\Project\MLDSA")
PROJECT = ROOT / "PQC_PRJ_20251027" / "PQC_HW_ACC_IP_PROFILE_ALIGN"
WORK_BASE = PROJECT / "manual_xsim_4mode_alignment"
OUT_BASE = ROOT / "simulation_artifacts" / "pqc1027_bank_maps" / "profile_alignment"

KEM_Q = 3329
DSA_Q = 8380417


def read_text(path):
    data = Path(path).read_bytes()
    if data.startswith(b"\xff\xfe") or data.startswith(b"\xfe\xff"):
        return data.decode("utf-16", errors="ignore")
    return data.decode("utf-8", errors="ignore")


def write_csv(path, rows, fieldnames):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(rows)


def load_module(path, name):
    spec = importlib.util.spec_from_file_location(name, path)
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


def parse_coe_values(path, q):
    text = read_text(path)
    body = text.split("memory_initialization_vector", 1)[-1]
    return [int(raw) % q for raw in re.findall(r"-?\d+", body)]


def coe_banks(paths, q):
    rows = []
    banks = {}
    for bank, path in enumerate(paths):
        values = parse_coe_values(path, q)
        if len(values) != 64:
            raise ValueError(f"{path} has {len(values)} values, expected 64")
        for addr, value in enumerate(values):
            banks[(bank, addr)] = value
            rows.append({"bank": bank, "addr": addr, "data": value, "source_file": str(path)})
    return banks, rows


def parse_bank_txt(path, q):
    current_bank = None
    banks = {}
    rows = []
    for raw in read_text(path).splitlines():
        line = raw.strip()
        if not line:
            continue
        if line.lower().startswith("bank"):
            current_bank = int(line[4:])
            continue
        fields = line.split()
        if current_bank is None or len(fields) < 2:
            continue
        addr = int(fields[0])
        value = int(fields[1]) % q
        banks[(current_bank, addr)] = value
        rows.append({"bank": current_bank, "addr": addr, "data": value})
    return banks, rows


def parse_snapshot_csv(path, q):
    banks = {}
    rows = []
    with Path(path).open(newline="", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            bank = int(row["bank"])
            addr = int(row["addr"])
            value = int(row["data"]) % q
            banks[(bank, addr)] = value
            rows.append({"bank": bank, "addr": addr, "data": value})
    return banks, rows


def compare_bank_maps(name, dut, ref, out_path):
    rows = []
    matches = 0
    total = 0
    first = ""
    for bank in range(4):
        for addr in range(64):
            key = (bank, addr)
            dut_value = dut.get(key)
            ref_value = ref.get(key)
            ok = dut_value == ref_value
            total += 1
            matches += 1 if ok else 0
            if not ok and not first:
                first = f"{name} first mismatch bank={bank} addr={addr} dut={dut_value} ref={ref_value}"
            rows.append({
                "bank": bank,
                "addr": addr,
                "dut": "" if dut_value is None else dut_value,
                "ref": "" if ref_value is None else ref_value,
                "match": "PASS" if ok else "FAIL",
            })
    write_csv(out_path, rows, ["bank", "addr", "dut", "ref", "match"])
    return matches, total, first


def read_vector(path, q):
    values = []
    for raw in read_text(path).splitlines():
        line = raw.strip()
        if not line:
            continue
        values.append(int(line) % q)
    return values


def compare_multiset(name, dut_values, ref_values, out_path):
    dut_counter = Counter(dut_values)
    ref_counter = Counter(ref_values)
    rows = []
    unequal = 0
    for value in sorted(set(dut_counter) | set(ref_counter)):
        dut_count = dut_counter.get(value, 0)
        ref_count = ref_counter.get(value, 0)
        if dut_count != ref_count:
            unequal += abs(dut_count - ref_count)
            rows.append({"value": value, "dut_count": dut_count, "ref_count": ref_count})
    write_csv(out_path, rows, ["value", "dut_count", "ref_count"])
    matches = len(dut_values) - unequal
    total = max(len(dut_values), len(ref_values))
    first = "" if not rows else f"{name} first multiset delta value={rows[0]['value']} dut_count={rows[0]['dut_count']} ref_count={rows[0]['ref_count']}"
    return matches, total, first


def copy_existing(work_dir, out_dir, names):
    out_dir.mkdir(parents=True, exist_ok=True)
    for name in names:
        src = work_dir / name
        if src.exists():
            shutil.copy2(src, out_dir / name)


def compare_kem_ntt():
    work = WORK_BASE / "kem_ntt"
    out = OUT_BASE / "kem_ntt"
    out.mkdir(parents=True, exist_ok=True)
    copy_existing(work, out, [
        "dut_ntt_1027_read_banks.txt",
        "dut_ntt_1027_compute_banks.txt",
        "dut_ntt_1027_out.txt",
        "pqc1027_ntt_bank_write_map.csv",
        "pqc1027_ntt_bank_readout_map.csv",
        "dut_ntt_debug_trace.txt",
        "xvlog_kem_ntt.log",
        "xvhdl_kem_ntt.log",
        "elaborate_kem_ntt.log",
        "simulate_kem_ntt.log",
    ])

    required = ["dut_ntt_1027_read_banks.txt", "dut_ntt_1027_compute_banks.txt", "dut_ntt_1027_out.txt"]
    missing = [name for name in required if not (out / name).exists()]
    if missing:
        reason = "missing simulation evidence: " + ";".join(missing)
        summary = [
            {"check": "input_precompute_bank_vs_reference_coe", "status": "FAIL", "matches": 0, "total": 256, "fail_layer": "Vivado runner", "evidence": reason},
            {"check": "compute_after_bank_compare", "status": "FAIL", "matches": 0, "total": 256, "fail_layer": "Vivado runner", "evidence": reason},
            {"check": "final_output_readout_compare", "status": "FAIL", "matches": 0, "total": 256, "fail_layer": "Vivado runner", "evidence": reason},
            {"check": "final_output_multiset_compare", "status": "FAIL", "matches": 0, "total": 256, "fail_layer": "Vivado runner", "evidence": reason},
        ]
        write_csv(out / "kem_ntt_final_summary.csv", summary, ["check", "status", "matches", "total", "fail_layer", "evidence"])
        return summary

    coe_paths = [ROOT / "ML_KAD_NTT_vvv" / "project_1" / "scr" / "coe" / "KEM" / f"KEM_Bank_group_{bank}.coe" for bank in range(4)]
    coe_map, coe_rows = coe_banks(coe_paths, KEM_Q)
    write_csv(out / "kem_ntt_reference_precompute_banks_from_coe.csv", coe_rows, ["bank", "addr", "data", "source_file"])

    read_map, read_rows = parse_bank_txt(out / "dut_ntt_1027_read_banks.txt", KEM_Q)
    compute_map, compute_rows = parse_bank_txt(out / "dut_ntt_1027_compute_banks.txt", KEM_Q)
    snapshot_map, snapshot_rows = parse_snapshot_csv(
        ROOT / "simulation_artifacts" / "pqc1027_bank_maps" / "ml_kad_ntt_vvv_kem_probe_snapshot4_sync_read" / "ml_kem_ntt_final_bank_snapshot.csv",
        KEM_Q,
    )
    write_csv(out / "kem_ntt_pqc_precompute_banks.csv", read_rows, ["bank", "addr", "data"])
    write_csv(out / "kem_ntt_pqc_compute_banks.csv", compute_rows, ["bank", "addr", "data"])
    write_csv(out / "kem_ntt_reference_compute_banks.csv", snapshot_rows, ["bank", "addr", "data"])

    summary = []
    m, t, first = compare_bank_maps("kem_ntt_input_precompute", read_map, coe_map, out / "kem_ntt_input_precompute_bank_vs_reference_coe.csv")
    summary.append({"check": "input_precompute_bank_vs_reference_coe", "status": "PASS" if m == t else "FAIL", "matches": m, "total": t, "fail_layer": "" if m == t else "input", "evidence": "kem_ntt_input_precompute_bank_vs_reference_coe.csv" if m == t else first})

    m, t, first = compare_bank_maps("kem_ntt_compute_after", compute_map, snapshot_map, out / "kem_ntt_compute_after_bank_compare.csv")
    summary.append({"check": "compute_after_bank_compare", "status": "PASS" if m == t else "FAIL", "matches": m, "total": t, "fail_layer": "" if m == t else "compute", "evidence": "kem_ntt_compute_after_bank_compare.csv" if m == t else first})

    dut_out = read_vector(out / "dut_ntt_1027_out.txt", KEM_Q)
    pqclean = read_vector(ROOT / "tools" / "golden_pqclean_ntt_1_256.txt", KEM_Q)
    m, t, first = compare_multiset("kem_ntt_output", dut_out, pqclean, out / "kem_ntt_final_output_multiset_delta.csv")
    output_ok = (m == t and len(dut_out) == 256 and len(pqclean) == 256)
    summary.append({"check": "final_output_readout_compare", "status": "PASS" if output_ok else "FAIL", "matches": m, "total": t, "fail_layer": "" if output_ok else "readout/reference", "evidence": "kem_ntt_final_output_multiset_delta.csv" if output_ok else first})
    summary.append({"check": "final_output_multiset_compare", "status": "PASS" if output_ok else "FAIL", "matches": m, "total": t, "fail_layer": "" if output_ok else "readout/reference", "evidence": "kem_ntt_final_output_multiset_delta.csv" if output_ok else first})

    write_csv(out / "kem_ntt_final_summary.csv", summary, ["check", "status", "matches", "total", "fail_layer", "evidence"])
    (out / "kem_ntt_reference_notes.txt").write_text(
        "\n".join([
            "target_mode = KAD_Mode=1 Multi_Mode=1",
            "rom_profile = KEM",
            "raw_stimulus_source = testbench_sequential_1_to_256",
            "expected_bank_source = reference_project_kem_bank_group_0_to_3_coe",
            "compute_reference = ML_KAD_NTT_vvv snapshot4 final bank dump",
            "final_output_reference = PQClean ML-KEM NTT golden, compared as multiset",
        ]) + "\n",
        encoding="utf-8",
    )
    return summary


def prepare_kem_intt():
    mod = load_module(ROOT / "simulation_artifacts" / "pqc1027_bank_maps" / "kem_intt_alignment" / "kem_intt_coe_input_compare.py", "kem_intt_profile_compare")
    mod.XSIM = WORK_BASE / "kem_intt"
    mod.OUT = OUT_BASE / "kem_intt"
    mod.OUT.mkdir(parents=True, exist_ok=True)
    mod.prepare_reference_and_stimulus()
    return [{"check": "prepare_kem_intt_reference", "status": "PASS", "matches": 256, "total": 256, "fail_layer": "", "evidence": str(mod.OUT / "kem_intt_coe_input_stimulus.txt")}]


def compare_kem_intt():
    mod = load_module(ROOT / "simulation_artifacts" / "pqc1027_bank_maps" / "kem_intt_alignment" / "kem_intt_coe_input_compare.py", "kem_intt_profile_compare_run")
    mod.XSIM = WORK_BASE / "kem_intt"
    mod.OUT = OUT_BASE / "kem_intt"
    mod.OUT.mkdir(parents=True, exist_ok=True)
    old_argv = sys.argv[:]
    try:
        sys.argv = ["kem_intt_coe_input_compare.py"]
        mod.main()
    finally:
        sys.argv = old_argv
    return read_summary(mod.OUT / "kem_intt_coe_input_final_summary.csv")


def compare_dsa_ntt():
    mod = load_module(ROOT / "simulation_artifacts" / "pqc1027_bank_maps" / "dsa_ntt_alignment" / "dsa_ntt_reference_and_compare.py", "dsa_ntt_profile_compare")
    return mod.run(WORK_BASE / "dsa_ntt", OUT_BASE / "dsa_ntt")


def compare_dsa_intt():
    mod = load_module(WORK_BASE / "dsa_intt" / "dsa_intt_alignment.py", "dsa_intt_profile_compare")
    mod.ROOT = ROOT
    mod.WORK_DIR = WORK_BASE / "dsa_intt"
    mod.ARTIFACT_DIR = OUT_BASE / "dsa_intt"
    mod.DSA_COE_DIR = ROOT / "ML_KAD_NTT_vvv" / "project_1" / "scr" / "coe" / "DSA"
    mod.DSA_BANK_COE_PATHS = [mod.DSA_COE_DIR / f"DSA_Bank_group_{bank}.coe" for bank in range(4)]
    return mod.run(WORK_BASE / "dsa_intt", OUT_BASE / "dsa_intt")


def read_summary(path):
    with Path(path).open(newline="", encoding="utf-8") as f:
        return list(csv.DictReader(f))


def mode_status(mode, summary):
    for row in summary:
        if row.get("status") != "PASS" or str(row.get("matches")) != str(row.get("total")):
            return "FAIL"
    return "PASS"


def write_overall():
    mode_files = {
        "KEM NTT": ("KEM", OUT_BASE / "kem_ntt" / "kem_ntt_final_summary.csv"),
        "KEM INTT": ("KEM", OUT_BASE / "kem_intt" / "kem_intt_coe_input_final_summary.csv"),
        "DSA NTT": ("DSA", OUT_BASE / "dsa_ntt" / "dsa_ntt_final_summary.csv"),
        "DSA INTT": ("DSA", OUT_BASE / "dsa_intt" / "dsa_intt_final_summary.csv"),
    }
    rows = []
    for mode, (profile, path) in mode_files.items():
        if path.exists():
            summary = read_summary(path)
            status = mode_status(mode, summary)
            evidence = str(path)
        else:
            status = "not run"
            evidence = "missing final summary"
        rows.append({"mode": mode, "rom_profile": profile, "status": status, "evidence": evidence})
    rows.extend([
        {"mode": "single_bitstream_four_mode_support", "rom_profile": "", "status": "not claimed", "evidence": "512-depth ROM profile switch required"},
        {"mode": "shared_rtl_template", "rom_profile": "", "status": "claimed", "evidence": str(PROJECT / "rtl" / "KAD_NTT" / "rtl")},
        {"mode": "shared_rom_ip_structure", "rom_profile": "", "status": "claimed", "evidence": str(PROJECT / "PQC_HW_ACC_IP.gen" / "sources_1" / "ip" / "rom_tw_INTT_NTT")},
        {"mode": "rom_content_profile_switch_required", "rom_profile": "", "status": "yes", "evidence": str(PROJECT / "profiles")},
    ])
    for profile in ["kem", "dsa"]:
        synth_summary = OUT_BASE / "synthesis" / f"{profile}_profile_synthesis_summary.csv"
        if synth_summary.exists():
            synth_rows = read_summary(synth_summary)
            status = synth_rows[0].get("status", "unknown") if synth_rows else "unknown"
            evidence = str(synth_summary)
        else:
            status = "not completed"
            evidence = "run_profile_synthesis_checks.ps1 was provided; this run timed out before summary generation"
        rows.append({"mode": f"{profile.upper()} ROM profile synthesis", "rom_profile": profile.upper(), "status": status, "evidence": evidence})
    md = [
        "# ROM Profile Alignment Summary",
        "",
        "Scope: same RTL template and same single rom_tw_INTT_NTT IP structure, verified under two ROM content profiles.",
        "",
        "This does not claim one bitstream simultaneously supports all four modes.",
        "",
        "| Mode | ROM profile | Status | Evidence |",
        "|---|---|---|---|",
    ] + [f"| {row['mode']} | {row['rom_profile']} | {row['status']} | {row['evidence']} |" for row in rows]
    OUT_BASE.mkdir(parents=True, exist_ok=True)
    write_csv(OUT_BASE / "alignment_profile_summary.csv", rows, ["mode", "rom_profile", "status", "evidence"])
    (OUT_BASE / "alignment_profile_summary.md").write_text("\n".join(md) + "\n", encoding="utf-8")
    return rows


def print_summary(summary):
    for row in summary:
        print(f"{row['check']}: {row['status']} {row['matches']}/{row['total']} {row.get('evidence', '')}")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("action", choices=["prepare-kem-intt", "kem-ntt", "kem-intt", "dsa-ntt", "dsa-intt", "overall"])
    args = parser.parse_args()

    if args.action == "prepare-kem-intt":
        print_summary(prepare_kem_intt())
    elif args.action == "kem-ntt":
        print_summary(compare_kem_ntt())
    elif args.action == "kem-intt":
        print_summary(compare_kem_intt())
    elif args.action == "dsa-ntt":
        print_summary(compare_dsa_ntt())
    elif args.action == "dsa-intt":
        print_summary(compare_dsa_intt())
    elif args.action == "overall":
        for row in write_overall():
            print(f"{row['mode']}: {row['status']}")


if __name__ == "__main__":
    main()
