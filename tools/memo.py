"""一行の文を、今日の日付つきで memo.md の末尾に足す道具。

使い方: python3 tools/memo.py 文  （Windows は python tools\\memo.py 文）
"""

import os
import sys
from datetime import date
from pathlib import Path

# どこから実行しても、tools の一つ上にある memo.md に書く
MEMO = Path(__file__).resolve().parent.parent / "memo.md"


def main():
    # 改行や余分な空白は一つの空白にまとめ、必ず一行にする
    text = " ".join(" ".join(sys.argv[1:]).split())
    if not text:
        sys.exit("使い方: python3 tools/memo.py 文（Windows は python tools\\memo.py 文）")

    line = f"- {date.today().isoformat()} {text}\n"
    with open(MEMO, "a+b") as f:
        # 末尾に改行がなければ、前の行とくっつかないように足す
        if f.seek(0, os.SEEK_END) > 0:
            f.seek(-1, os.SEEK_END)
            if f.read(1) != b"\n":
                line = "\n" + line
        f.write(line.encode("utf-8"))
    print("memo.md に足しました:", line.strip())


if __name__ == "__main__":
    main()
