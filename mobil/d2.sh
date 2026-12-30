set -e
python3 - <<'PY'
import re, sys
p = "mobil/src/app/(tabs)/index.tsx"
s = open(p, encoding="utf-8").read()
pat = re.compile(r"<Pressable onPress=\{\(\) => setSelected\(null\)\}.*?\n        \}\)\}\n", re.S)
new = (
"<Text onPress={() => setSelected(null)} style={[styles.chip, styles.chipText, !selected && styles.chipActive, !selected && styles.chipTextActive]}>Tümü</Text>\n"
"        {tops.map((c) => {\n"
"          const active = selectedTop === c.id;\n"
"          return (\n"
"            <Text key={c.id} onPress={() => setSelected(c.id)} style={[styles.chip, styles.chipText, active && styles.chipActive, active && styles.chipTextActive]}>{c.name}</Text>\n"
"          );\n"
"        })}\n")
m = pat.search(s)
if not m or "  chip: {\n" not in s:
    print("HATA: dosya beklenen halde değil, değişiklik yapılmadı.")
    sys.exit(1)
s = s[:m.start()] + new + s[m.end():]
s = s.replace("  chip: {\n", "  chip: {\n    overflow: 'hidden',\n    textAlign: 'center',\n", 1)
open(p, "w", encoding="utf-8").write(s)
print("TAMAM: kategori etiketleri yeniden yazıldı.")
PY