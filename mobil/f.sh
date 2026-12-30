set -e
cd "$(dirname "$0")"
[ -d mobil ] || cd ..
python3 - <<'PY'
import re, sys
p = "mobil/src/app/(tabs)/index.tsx"
s = open(p, encoding="utf-8").read()
m = re.search(r"(</SafeAreaView>\n)(.*?)(\n      \{loading \? \()", s, re.S)
anchor = "  return (\n    <View style={styles.root}>"
style_anchor = "  list: { paddingHorizontal: spacing.sm, paddingBottom: spacing.xl },"
list_anchor = "          ListEmptyComponent="
if not m or s.count(anchor) != 1 or style_anchor not in s or list_anchor not in s or "ListHeaderComponent" in s:
    print("HATA: dosya beklenen halde değil (ya da zaten düzeltilmiş), değişiklik yapılmadı.")
    sys.exit(1)
header = """  const chipsHeader = (
    <View style={styles.catRow}>
      <Pressable onPress={() => setSelected(null)} style={[styles.catChip, !selected && styles.catChipActive]}>
        <Text style={[styles.catText, !selected && styles.catTextActive]}>Tümü</Text>
      </Pressable>
      {tops.map((c) => {
        const active = selectedTop === c.id;
        return (
          <Pressable key={c.id} onPress={() => setSelected(c.id)} style={[styles.catChip, active && styles.catChipActive]}>
            <Text style={[styles.catText, active && styles.catTextActive]}>{c.name}</Text>
          </Pressable>
        );
      })}
    </View>
  );

"""
styles = """  catRow: { flexDirection: 'row', flexWrap: 'wrap', gap: 8, paddingHorizontal: 10, paddingTop: 12, paddingBottom: 6 },
  catChip: { paddingHorizontal: 16, paddingVertical: 9, borderRadius: 999, backgroundColor: '#FFFFFF', borderWidth: 1, borderColor: '#E3E7ED' },
  catChipActive: { backgroundColor: '#FF6B1A', borderColor: '#FF6B1A' },
  catText: { fontSize: 14, fontWeight: '700', color: '#0B1F3A' },
  catTextActive: { color: '#FFFFFF' },
"""
s = s[:m.start()] + m.group(1) + m.group(3) + s[m.end():]
s = s.replace(anchor, header + anchor, 1)
s = s.replace(list_anchor, "          ListHeaderComponent={chipsHeader}\n" + list_anchor, 1)
s = s.replace(style_anchor, styles + style_anchor, 1)
open(p, "w", encoding="utf-8").write(s)
print("TAMAM: kategori etiketleri listenin içine taşındı.")
PY