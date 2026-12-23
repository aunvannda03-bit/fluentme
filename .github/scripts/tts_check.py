"""Prints format and quality numbers for one Gemini TTS response (no audio kept)."""
import array
import base64
import json
import sys

j = json.load(open(sys.argv[1]))
p = ((j.get("candidates") or [{}])[0].get("content") or {}).get("parts", [{}])[0].get("inlineData") or {}
if not p:
    sys.exit()
raw = base64.b64decode(p["data"])
a = array.array("h")
a.frombytes(raw[: len(raw) // 2 * 2])
peak = max((abs(x) for x in a), default=0)
clip = sum(1 for x in a if abs(x) >= 32000)
clicks = sum(1 for i in range(1, len(a)) if abs(a[i] - a[i - 1]) > 12000)
b = array.array("h", a)
b.byteswap()
swapped = sum(1 for i in range(1, len(b)) if abs(b[i] - b[i - 1]) > 12000)
print(f"   mime={p.get('mimeType')} samples={len(a)} peak={peak} clipped={clip} clicks={clicks} (if byte-swapped: {swapped})")
