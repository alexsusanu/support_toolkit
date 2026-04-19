# Usage: python3 fix_csv.py product_material_import.csv
# Works for any CSV regardless of delimiter or content. The only assumption is that quotes (") are used for field
# quoting — which is standard.
#
import sys


def fix_csv(filepath: str, delimiter: str = ";") -> None:
    with open(filepath, "rb") as f:
        data = f.read()

    data = data.replace(b"\xa0", b" ")

    lines = data.split(b"\n")
    fixed: list[bytes] = []
    i = 0
    while i < len(lines):
        line = lines[i].rstrip(b"\r")
        while line.count(b'"') % 2 == 1 and i + 1 < len(lines):
            i += 1
            line = line + b" " + lines[i].rstrip(b"\r")
        fixed.append(line)
        i += 1

    with open(filepath, "wb") as f:
        f.write(b"\r\n".join(fixed))


if __name__ == "__main__":
    args: list[str] = sys.argv
    fix_csv(sys.argv[1])  # type: ignore
