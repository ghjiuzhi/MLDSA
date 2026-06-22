#!/usr/bin/env python3
import csv
import re
import subprocess
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(r"E:\Project\MLDSA")
PROFILE = ROOT / "simulation_artifacts" / "pqc1027_bank_maps" / "profile_alignment"
OUT = PROFILE / "pqclean_c_compare"
KEM_Q = 3329
DSA_Q = 8380417


def read_text(path):
    data = Path(path).read_bytes()
    if data.startswith(b"\xff\xfe") or data.startswith(b"\xfe\xff"):
        return data.decode("utf-16", errors="ignore")
    return data.decode("utf-8", errors="ignore").replace("\x00", "")


def read_vector(path, q):
    return [int(x.strip()) % q for x in read_text(path).splitlines() if x.strip()]


def write_vector(path, values):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("\n".join(str(v) for v in values) + "\n", encoding="utf-8")


def write_csv(path, rows, fields):
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=fields)
        w.writeheader()
        w.writerows(rows)


def parse_coe(path, q):
    text = read_text(path)
    body = text.split("memory_initialization_vector", 1)[-1]
    return [int(x) % q for x in re.findall(r"-?\d+", body)]


def read_bank_csv(path, q, value_field="data"):
    rows = []
    with Path(path).open(newline="", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            rows.append({
                "bank": int(row["bank"]),
                "addr": int(row["addr"]),
                "data": int(row[value_field]) % q,
            })
    return rows


def read_map_csv(path, q):
    with Path(path).open(newline="", encoding="utf-8") as f:
        return [
            {k: v for k, v in row.items()}
            for row in csv.DictReader(f)
        ]


def multiset_matches(a, b):
    ca = Counter(a)
    cb = Counter(b)
    return sum(min(ca[x], cb[x]) for x in set(ca) | set(cb))


def exact_matches(a, b):
    return sum(1 for x, y in zip(a, b) if x == y)


def first_mismatches(a, b, n=8):
    out = []
    for i, (x, y) in enumerate(zip(a, b)):
        if x != y:
            out.append({"index": i, "dut": x, "ref": y})
            if len(out) >= n:
                break
    return out


def value_positions(values):
    pos = defaultdict(list)
    for idx, value in enumerate(values):
        pos[value].append(idx)
    return pos


def unique_value_index(values):
    pos = value_positions(values)
    return {value: indexes[0] for value, indexes in pos.items() if len(indexes) == 1}


def run_cli(exe, mode, inp, out):
    with out.open("w", encoding="utf-8") as f:
        subprocess.run([str(exe), mode, str(inp)], check=True, stdout=f)


def center_mod(value, q):
    value %= q
    if value > q // 2:
        value -= q
    return value


def kem_intt_from_pqclean_ntt_order():
    pqclean_ntt = read_vector(OUT / "pqclean_kem_ntt_1_256.txt", KEM_Q)
    coe_paths = [
        ROOT / "ML_KAD_NTT_vvv" / "project_1" / "scr" / "coe" / "KEM" / f"KEM_Bank_group_intt_{bank}.coe"
        for bank in range(4)
    ]
    coe_rows = []
    for bank, path in enumerate(coe_paths):
        for addr, value in enumerate(parse_coe(path, KEM_Q)):
            coe_rows.append({"bank": bank, "addr": addr, "data": value})

    pq_pos = value_positions(pqclean_ntt)
    pq_used = defaultdict(int)
    pq_input = [None] * 256
    pq_input_signed = [None] * 256
    map_rows = []
    for row in coe_rows:
        indexes = pq_pos.get(row["data"], [])
        used = pq_used[row["data"]]
        idx = indexes[used] if used < len(indexes) else None
        if idx is not None:
            pq_used[row["data"]] += 1
            pq_input[idx] = row["data"]
            pq_input_signed[idx] = center_mod(row["data"], KEM_Q)
        map_rows.append({**row, "pqclean_ntt_index": "" if idx is None else idx, "pqclean_signed_value": "" if idx is None else center_mod(row["data"], KEM_Q)})

    missing = [i for i, value in enumerate(pq_input) if value is None]
    if missing:
        raise RuntimeError(f"KEM INTT COE cannot be mapped to PQClean NTT order; missing={missing[:8]}")

    input_path = OUT / "kem_intt_input_reordered_to_pqclean_ntt_order.txt"
    signed_input_path = OUT / "kem_intt_input_reordered_to_pqclean_ntt_signed_order.txt"
    ref_path = OUT / "pqclean_kem_intt_from_reordered_coe.txt"
    write_vector(input_path, pq_input)
    write_vector(signed_input_path, pq_input_signed)
    run_cli(ROOT / "tools" / "pqclean_mlkem_ntt_cli.exe", "intt", signed_input_path, ref_path)
    write_csv(OUT / "kem_intt_coe_to_pqclean_ntt_index_map.csv", map_rows, ["bank", "addr", "data", "pqclean_ntt_index", "pqclean_signed_value"])
    return read_vector(ref_path, KEM_Q)


def compare_dut_to_ref_with_value_map(mode, dut, ref, q):
    rows = []
    ref_pos = value_positions(ref)
    used = defaultdict(int)
    matches = 0
    for out_idx, value in enumerate(dut):
        candidates = ref_pos.get(value, [])
        used_i = used[value]
        ref_idx = candidates[used_i] if used_i < len(candidates) else ""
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
    write_csv(OUT / f"{mode}_dut_output_to_pqclean_value_map.csv", rows, ["output_index", "dut_value", "pqclean_ref_index", "pqclean_ref_value", "match"])
    return matches


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    summary = []

    modes = [
        ("kem_ntt", KEM_Q, PROFILE / "kem_ntt" / "dut_ntt_1027_out.txt", OUT / "pqclean_kem_ntt_1_256.txt"),
        ("dsa_ntt", DSA_Q, PROFILE / "dsa_ntt" / "dsa_ntt_out.txt", OUT / "pqclean_dsa_ntt_1_256.txt"),
        ("dsa_intt", DSA_Q, PROFILE / "dsa_intt" / "dsa_intt_out.txt", OUT / "pqclean_dsa_intt_from_dsa_coe_stream.txt"),
    ]

    kem_intt_ref = kem_intt_from_pqclean_ntt_order()
    kem_intt_dut = read_vector(PROFILE / "kem_intt" / "kem_intt_coe_input_out.txt", KEM_Q)
    modes.append(("kem_intt_reordered_input", KEM_Q, PROFILE / "kem_intt" / "kem_intt_coe_input_out.txt", OUT / "pqclean_kem_intt_from_reordered_coe.txt"))

    for mode, q, dut_path, ref_path in modes:
        dut = read_vector(dut_path, q)
        ref = read_vector(ref_path, q)
        mapped = compare_dut_to_ref_with_value_map(mode, dut, ref, q)
        summary.append({
            "mode": mode,
            "dut_count": len(dut),
            "ref_count": len(ref),
            "exact_matches": exact_matches(dut, ref),
            "multiset_matches": multiset_matches(dut, ref),
            "value_map_matches": mapped,
            "total": 256,
            "first_mismatches": "; ".join(f"idx={r['index']} dut={r['dut']} ref={r['ref']}" for r in first_mismatches(dut, ref, 4)),
        })

    write_csv(
        OUT / "pqclean_alignment_diagnosis_summary.csv",
        summary,
        ["mode", "dut_count", "ref_count", "exact_matches", "multiset_matches", "value_map_matches", "total", "first_mismatches"],
    )
    for row in summary:
        print(f"{row['mode']}: exact={row['exact_matches']}/256 multiset={row['multiset_matches']}/256 value_map={row['value_map_matches']}/256")


if __name__ == "__main__":
    main()
