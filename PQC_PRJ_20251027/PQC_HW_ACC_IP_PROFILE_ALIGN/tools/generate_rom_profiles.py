#!/usr/bin/env python3
from pathlib import Path


PROJECT = Path(__file__).resolve().parents[1]
SOURCE = PROJECT.parent / "PQC_HW_ACC_IP"

KEM_SOURCE_MIF = SOURCE / "PQC_HW_ACC_IP.ip_user_files" / "mem_init_files" / "rom_tw_INTT_NTT.mif"
DSA_SOURCE_COE = PROJECT / "rtl" / "KAD_NTT" / "coe" / "DSA" / "DSA_mont_row.coe"

KEM_PROFILE = PROJECT / "profiles" / "kem" / "rom_tw_INTT_NTT.mif"
DSA_PROFILE = PROJECT / "profiles" / "dsa" / "rom_tw_INTT_NTT.mif"


def parse_coe_vectors(path: Path) -> list[str]:
    rows: list[str] = []
    in_vector = False
    for raw in path.read_text(encoding="utf-8", errors="ignore").splitlines():
        line = raw.strip()
        if not line:
            continue
        if line.lower().startswith("memory_initialization_vector"):
            in_vector = True
            continue
        if not in_vector:
            continue
        line = line.rstrip(",;").strip()
        if line:
            rows.append(line)
    return rows


def write_text(path: Path, rows: list[str]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("\n".join(rows) + "\n", encoding="ascii")


def main() -> None:
    if not KEM_SOURCE_MIF.exists():
        raise SystemExit(f"missing KEM source MIF: {KEM_SOURCE_MIF}")
    if not DSA_SOURCE_COE.exists():
        raise SystemExit(f"missing DSA source COE: {DSA_SOURCE_COE}")

    kem_rows = [line.strip() for line in KEM_SOURCE_MIF.read_text(encoding="ascii").splitlines() if line.strip()]
    if len(kem_rows) != 256:
        raise SystemExit(f"KEM profile source must have 256 rows, got {len(kem_rows)}")
    if any(len(row) != 69 or set(row) - {"0", "1"} for row in kem_rows):
        raise SystemExit("KEM profile source must contain 69-bit binary rows")

    dsa_rows = parse_coe_vectors(DSA_SOURCE_COE)
    if len(dsa_rows) != 512:
        raise SystemExit(f"DSA profile source must have 512 rows, got {len(dsa_rows)}")
    if any(len(row) != 69 or set(row) - {"0", "1"} for row in dsa_rows):
        raise SystemExit("DSA profile source must contain 69-bit binary rows")

    write_text(KEM_PROFILE, kem_rows)
    write_text(DSA_PROFILE, dsa_rows)

    print(f"KEM profile: {KEM_PROFILE} rows={len(kem_rows)}")
    print(f"DSA profile: {DSA_PROFILE} rows={len(dsa_rows)}")


if __name__ == "__main__":
    main()
