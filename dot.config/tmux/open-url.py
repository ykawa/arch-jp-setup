#!/usr/bin/env python3
# tmux の Ctrl+クリックから呼ばれ、クリック位置の URL をブラウザで開く
#
#   open-url.py --link=<mouse_hyperlink> --line=<mouse_line> --x=<mouse_x>
#
# - OSC 8 のハイパーリンクがあればそれを優先して開く
# - なければクリックした行から URL らしい文字列を探し、クリック位置（セル単位の列）にあるものを開く
# - 全角文字は 2 セルとして列を数える
import re
import subprocess
import sys
import unicodedata

URL_RE = re.compile(r"(?:(?:https?|ftp|file)://|www\.)[!-~]+")
TRAILING = ".,;:!?'\"`>"
PAIRS = {")": "(", "]": "[", "}": "{"}


def args():
    result = {"link": "", "line": "", "x": "-1"}
    for arg in sys.argv[1:]:
        key, _, value = arg.partition("=")
        result[key.lstrip("-")] = value
    return result


def cell_width(ch):
    if unicodedata.combining(ch):
        return 0
    return 2 if unicodedata.east_asian_width(ch) in ("W", "F") else 1


def trim(url):
    # 文末の句読点や、URL の外側の閉じ括弧を落とす
    while url:
        last = url[-1]
        if last in TRAILING:
            url = url[:-1]
        elif last in PAIRS and url.count(last) > url.count(PAIRS[last]):
            url = url[:-1]
        else:
            break
    return url


def find_url(line, x):
    # 文字の位置 → セルの開始列
    cols, col = [], 0
    for ch in line:
        cols.append(col)
        col += cell_width(ch)
    cols.append(col)

    found = []
    for m in URL_RE.finditer(line):
        url = trim(m.group(0))
        start, end = cols[m.start()], cols[m.start() + len(url)]
        if start <= x < end:
            return url
        found.append(url)
    # 列が取れないときは、行に URL が 1 つだけならそれを開く
    return found[0] if len(found) == 1 and x < 0 else None


def main():
    a = args()
    url = a["link"] or find_url(a["line"], int(a["x"] or -1))
    if not url:
        return
    if url.startswith("www."):
        url = "https://" + url
    subprocess.Popen(
        ["xdg-open", url],
        stdin=subprocess.DEVNULL,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True,
    )


if __name__ == "__main__":
    main()
