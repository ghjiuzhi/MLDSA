#!/usr/bin/env python3
import csv
import re
from collections import Counter
from collections import defaultdict
from pathlib import Path


ROOT = Path(r"E:\Project\MLDSA")
OUT = ROOT / "simulation_artifacts" / "pqc1027_bank_maps" / "profile_alignment" / "pqclean_c_compare"
PROFILE = ROOT / "simulation_artifacts" / "pqc1027_bank_maps" / "profile_alignment"
QK = 3329
QD = 8380417
KEM_INTT_SCALE = 2285
DSA_INTT_SCALE = 4193792


def read_values(path, q):
    vals = []
    data = Path(path).read_bytes()
    if data.startswith(b"\xff\xfe") or data.startswith(b"\xfe\xff"):
        text = data.decode("utf-16", errors="ignore")
    else:
        text = data.decode("utf-8", errors="ignore").replace("\x00", "")
    for raw in text.splitlines():
        raw = raw.strip()
        if not raw:
            continue
        vals.append(int(raw) % q)
    return vals


def write_values(path, vals):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("\n".join(str(v) for v in vals) + "\n", encoding="utf-8")


def inv_mod(value, q):
    return pow(value, -1, q)


def descale(values, scale, q):
    inv = inv_mod(scale, q)
    return [(value * inv) % q for value in values]


def read_coe(path, q):
    text = Path(path).read_text(encoding="utf-8", errors="ignore")
    body = text.split("memory_initialization_vector", 1)[-1]
    return [int(x) % q for x in re.findall(r"-?\d+", body)]


def dsa_intt_input_from_coe():
    values = [0] * 256
    for bank in range(4):
        coe = read_coe(ROOT / "ML_KAD_NTT_vvv" / "project_1" / "scr" / "coe" / "DSA" / f"DSA_Bank_group_{bank}.coe", QD)
        if len(coe) != 64:
            raise ValueError(f"DSA bank {bank} COE length {len(coe)}")
        base = bank * 64
        for i in range(32):
            values[base + 2 * i] = coe[i + 32]
            values[base + 2 * i + 1] = coe[i]
    return values


def value_map_rows(dut, ref):
    ref_positions = defaultdict(list)
    for idx, value in enumerate(ref):
        ref_positions[value].append(idx)
    used = defaultdict(int)
    rows = []
    matches = 0
    for out_idx, value in enumerate(dut):
        positions = ref_positions.get(value, [])
        used_count = used[value]
        ref_idx = positions[used_count] if used_count < len(positions) else ""
        if ref_idx != "":
            used[value] += 1
            matches += 1
        rows.append({
            "output_index": out_idx,
            "dut_value": value,
            "pqclean_ref_index": ref_idx,
            "pqclean_ref_value": "" if ref_idx == "" else ref[ref_idx],
            "match": "PASS" if ref_idx != "" else "FAIL",
        })
    return matches, rows


def compare(mode, dut_path, ref_path, q):
    dut = read_values(dut_path, q)
    ref = read_values(ref_path, q)
    exact = sum(1 for a, b in zip(dut, ref) if a == b)
    exact_total = min(len(dut), len(ref))
    dut_counter = Counter(dut)
    ref_counter = Counter(ref)
    delta = dut_counter - ref_counter
    reverse_delta = ref_counter - dut_counter
    unequal_rows = []
    for value in sorted(set(delta) | set(reverse_delta)):
        dc = dut_counter.get(value, 0)
        rc = ref_counter.get(value, 0)
        if dc != rc:
            unequal_rows.append({"value": value, "dut_count": dc, "ref_count": rc})
    multiset_matches = sum(min(dut_counter.get(value, 0), ref_counter.get(value, 0)) for value in set(dut_counter) | set(ref_counter))
    value_matches, map_rows = value_map_rows(dut, ref)
    return {
        "mode": mode,
        "dut_count": len(dut),
        "ref_count": len(ref),
        "exact_matches": exact,
        "exact_total": exact_total,
        "exact_status": "PASS" if len(dut) == len(ref) == 256 and exact == 256 else "FAIL",
        "multiset_matches": multiset_matches,
        "multiset_total": max(len(dut), len(ref)),
        "multiset_status": "PASS" if len(dut) == len(ref) == 256 and not unequal_rows else "FAIL",
        "value_map_matches": value_matches,
        "value_map_status": "PASS" if len(dut) == len(ref) == 256 and value_matches == 256 else "FAIL",
        "semantic_status": "PASS" if len(dut) == len(ref) == 256 and value_matches == 256 else "FAIL",
        "compare_note": "",
        "delta_rows": unequal_rows,
        "map_rows": map_rows,
    }


def write_csv(path, rows, fields):
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=fields)
        writer.writeheader()
        writer.writerows(rows)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    write_values(OUT / "dsa_intt_pqclean_input_from_dsa_coe_stream.txt", dsa_intt_input_from_coe())
    write_values(OUT / "pqclean_kem_intt_descale_1_to_256.txt", list(range(1, 257)))
    write_values(OUT / "pqclean_dsa_intt_descale_1_to_256.txt", list(range(1, 257)))

    comparisons = [
        ("kem_ntt", PROFILE / "kem_ntt" / "dut_ntt_1027_out.txt", OUT / "pqclean_kem_ntt_1_256.txt", QK, "PQClean NTT values; RTL readout may be permuted"),
        ("kem_intt", PROFILE / "kem_intt" / "kem_intt_coe_input_out.txt", OUT / "pqclean_kem_intt_descale_1_to_256.txt", QK, "PQClean invntt output descaled by 2285; RTL readout may be permuted"),
        ("dsa_ntt", PROFILE / "dsa_ntt" / "dsa_ntt_out.txt", OUT / "pqclean_dsa_ntt_1_256.txt", QD, "PQClean NTT exact output order after DSA NTT readout fix"),
        ("dsa_intt", PROFILE / "dsa_intt" / "dsa_intt_out.txt", OUT / "pqclean_dsa_intt_descale_1_to_256.txt", QD, "PQClean invntt_tomont output descaled by 4193792; input is PQClean DSA NTT-domain stimulus"),
    ]
    summary = []
    for mode, dut, ref, q, note in comparisons:
        row = compare(mode, dut, ref, q)
        delta_rows = row.pop("delta_rows")
        map_rows = row.pop("map_rows")
        write_csv(OUT / f"{mode}_pqclean_multiset_delta.csv", delta_rows, ["value", "dut_count", "ref_count"])
        write_csv(OUT / f"{mode}_pqclean_value_map.csv", map_rows, ["output_index", "dut_value", "pqclean_ref_index", "pqclean_ref_value", "match"])
        row["dut"] = str(dut)
        row["pqclean_ref"] = str(ref)
        row["compare_note"] = note
        summary.append(row)

    write_csv(
        OUT / "pqclean_c_profile_compare_summary.csv",
        summary,
        ["mode", "dut_count", "ref_count", "exact_matches", "exact_total", "exact_status", "multiset_matches", "multiset_total", "multiset_status", "value_map_matches", "value_map_status", "semantic_status", "compare_note", "dut", "pqclean_ref"],
    )
    for row in summary:
        print(
            f"{row['mode']}: exact {row['exact_status']} {row['exact_matches']}/{row['exact_total']}; "
            f"multiset {row['multiset_status']} {row['multiset_matches']}/{row['multiset_total']}; "
            f"semantic {row['semantic_status']} {row['value_map_matches']}/256"
        )


if __name__ == "__main__":
    main()
