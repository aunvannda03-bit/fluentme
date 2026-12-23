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

# The same clean-up the ai-voice function does (WAV header removed, clicks
# smoothed, level lowered), to confirm it removes the crackle.
if raw[:4] == b"RIFF":
    i = 12
    while i + 8 <= len(raw):
        cid, size = raw[i:i + 4], int.from_bytes(raw[i + 4:i + 8], "little")
        if cid == b"fmt ":
            rate = int.from_bytes(raw[i + 12:i + 16], "little")
            print(f"   WAV header: rate={rate} channels={int.from_bytes(raw[i + 10:i + 12], 'little')} bits={int.from_bytes(raw[i + 22:i + 24], 'little')}")
        if cid == b"data":
            if size in (0, 0xFFFFFFFF) or i + 8 + size > len(raw):
                size = len(raw) - i - 8
            raw = raw[i + 8:i + 8 + size - size % 2]
            break
        i += 8 + size + size % 2
    a = array.array("h")
    a.frombytes(raw)
s = [float(x) for x in a]
for i in range(1, len(s) - 1):
    x, y = s[i - 1], s[i + 1]
    if abs(s[i] - x) > 9000 and abs(s[i] - y) > 9000 and abs(x - y) < 9000:
        s[i] = (x + y) / 2
prev = s[0]
for i in range(1, len(s) - 1):
    cur = s[i]
    s[i] = 0.25 * prev + 0.5 * cur + 0.25 * s[i + 1]
    prev = cur
pk = max((abs(x) for x in s), default=1) or 1
g = 26000 / pk if pk > 26000 else 1
s = [x * g for x in s]
c = sum(1 for i in range(1, len(s)) if abs(s[i] - s[i - 1]) > 12000)
print(f"   after clean-up: peak={int(max(abs(x) for x in s))} clicks={c}")
