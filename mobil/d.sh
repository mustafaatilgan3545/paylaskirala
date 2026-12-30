set -e
python3 - <<'PY'
import sys
p = "mobil/src/app/(tabs)/index.tsx"
s = open(p, encoding="utf-8").read()
a = '<ScrollView horizontal showsHorizontalScrollIndicator={false} style={styles.chipScroll} contentContainerStyle={styles.chipRow}>'
b = '</ScrollView>'
c = "chipRow: { paddingHorizontal: spacing.lg, paddingVertical: spacing.md, gap: spacing.sm },"
if a not in s or s.count(b) != 1 or c not in s:
    print("HATA: dosya beklenen halde değil, değişiklik yapılmadı.")
    sys.exit(1)
s = s.replace(a, '<View style={styles.chipRow}>').replace(b, '</View>')
s = s.replace(c, "chipRow: { flexDirection: 'row', flexWrap: 'wrap', paddingHorizontal: spacing.lg, paddingVertical: spacing.md, gap: spacing.sm },")
open(p, "w", encoding="utf-8").write(s)
print("TAMAM: kategori etiketleri düzeltildi.")
PY