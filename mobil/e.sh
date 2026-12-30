#!/usr/bin/env bash
# PAYLAŞKİRALA - İlan detay ekranı
# paylaskirala klasöründe çalıştırılır:  bash e.sh   (mobil içindeyse: bash mobil/e.sh)
set -e
cd "$(dirname "$0")"
[ -d mobil ] || cd ..
cd mobil

echo "==> Kontroller"
python3 - <<'PY'
import sys
idx = open("src/app/(tabs)/index.tsx", encoding="utf-8").read()
fmt = open("src/lib/format.ts", encoding="utf-8").read()
need = [
  (idx, "import { useLocalSearchParams } from 'expo-router';"),
  (idx, "  const first = [...item.listing_images]"),
  (idx, "      <View style={styles.card}>\n        {first ? ("),
  (idx, "      </View>\n    </View>\n  );\n}\n\nexport default function ExploreScreen"),
  (fmt, "function money(value: number): string {"),
]
for text, snippet in need:
    if snippet not in text:
        print("HATA: dosyalar beklenen halde değil, hiçbir şey değiştirilmedi.")
        print("Eksik parça:", snippet.splitlines()[0])
        sys.exit(1)
print("OK")
PY

echo "==> Detay ekranı yazılıyor"
mkdir -p src/app/listing

cat > "src/app/listing/[id].tsx" <<'EOF'
import { useCallback, useEffect, useState } from 'react';
import {
  ActivityIndicator,
  Image,
  NativeScrollEvent,
  NativeSyntheticEvent,
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  useWindowDimensions,
  View,
} from 'react-native';
import { useLocalSearchParams, useRouter } from 'expo-router';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { Ionicons } from '@expo/vector-icons';
import { supabase } from '../../lib/supabase';
import { money } from '../../lib/format';
import { colors, radius, spacing } from '../../theme';

interface Detail {
  id: string;
  title: string;
  description: string;
  city: string | null;
  address_hint: string | null;
  price_daily: number | null;
  price_weekly: number | null;
  price_monthly: number | null;
  deposit: number;
  rental_terms: string | null;
  categories: { name: string } | null;
  profiles: { full_name: string | null; is_verified: boolean } | null;
  listing_images: { url: string; sort_order: number }[];
}

interface Range {
  start_date: string;
  end_date: string;
}

function trDate(iso: string): string {
  const [y, m, d] = iso.split('-');
  return `${d}.${m}.${y}`;
}

export default function ListingDetailScreen() {
  const { id } = useLocalSearchParams<{ id: string }>();
  const router = useRouter();
  const insets = useSafeAreaInsets();
  const { width } = useWindowDimensions();

  const [item, setItem] = useState<Detail | null>(null);
  const [booked, setBooked] = useState<Range[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [page, setPage] = useState(0);

  const load = useCallback(async () => {
    setError(null);
    const [l, b] = await Promise.all([
      supabase
        .from('listings')
        .select(
          'id,title,description,city,address_hint,price_daily,price_weekly,price_monthly,deposit,rental_terms,categories(name),profiles(full_name,is_verified),listing_images(url,sort_order)'
        )
        .eq('id', id)
        .maybeSingle(),
      supabase.from('booked_ranges').select('start_date,end_date').eq('listing_id', id).order('start_date'),
    ]);
    if (l.error) setError(l.error.message);
    else if (!l.data) setError('İlan bulunamadı.');
    else setItem(l.data as unknown as Detail);
    if (!b.error) setBooked((b.data ?? []) as unknown as Range[]);
    setLoading(false);
  }, [id]);

  useEffect(() => {
    load();
  }, [load]);

  const images = item ? [...item.listing_images].sort((a, b) => a.sort_order - b.sort_order) : [];

  const onPage = (e: NativeSyntheticEvent<NativeScrollEvent>) => {
    setPage(Math.round(e.nativeEvent.contentOffset.x / width));
  };

  const prices: [string, number][] = [];
  if (item?.price_daily != null) prices.push(['Günlük', item.price_daily]);
  if (item?.price_weekly != null) prices.push(['Haftalık', item.price_weekly]);
  if (item?.price_monthly != null) prices.push(['Aylık', item.price_monthly]);

  return (
    <View style={styles.root}>
      <Pressable onPress={() => router.back()} style={[styles.back, { top: insets.top + 8 }]} hitSlop={8}>
        <Ionicons name="arrow-back" size={22} color={colors.navy} />
      </Pressable>

      {loading ? (
        <ActivityIndicator style={styles.center} size="large" color={colors.orange} />
      ) : error || !item ? (
        <View style={styles.center}>
          <Text style={styles.errorTitle}>İlan açılamadı</Text>
          <Text style={styles.errorText}>{error}</Text>
          <Pressable
            onPress={() => {
              setLoading(true);
              load();
            }}
            style={styles.retry}
          >
            <Text style={styles.retryText}>Tekrar dene</Text>
          </Pressable>
        </View>
      ) : (
        <ScrollView contentContainerStyle={{ paddingBottom: insets.bottom + spacing.xl }}>
          {images.length > 0 ? (
            <View>
              <ScrollView
                horizontal
                pagingEnabled
                showsHorizontalScrollIndicator={false}
                onMomentumScrollEnd={onPage}
              >
                {images.map((im) => (
                  <Image key={im.url} source={{ uri: im.url }} style={{ width, height: 320 }} resizeMode="cover" />
                ))}
              </ScrollView>
              {images.length > 1 ? (
                <View style={styles.counter}>
                  <Text style={styles.counterText}>
                    {page + 1} / {images.length}
                  </Text>
                </View>
              ) : null}
            </View>
          ) : (
            <View style={[styles.noImage, { width }]}>
              <Ionicons name="image-outline" size={48} color={colors.textMuted} />
            </View>
          )}

          <View style={styles.body}>
            {item.categories ? (
              <View style={styles.tag}>
                <Text style={styles.tagText}>{item.categories.name}</Text>
              </View>
            ) : null}
            <Text style={styles.title}>{item.title}</Text>
            {item.city ? (
              <View style={styles.row}>
                <Ionicons name="location-outline" size={16} color={colors.textMuted} />
                <Text style={styles.city}>
                  {item.city}
                  {item.address_hint ? ' · ' + item.address_hint : ''}
                </Text>
              </View>
            ) : null}

            <View style={styles.priceRow}>
              {prices.map(([label, value]) => (
                <View key={label} style={styles.priceBox}>
                  <Text style={styles.priceLabel}>{label}</Text>
                  <Text style={styles.priceValue}>{money(value)}</Text>
                </View>
              ))}
            </View>

            <View style={styles.infoRow}>
              <Ionicons name="shield-checkmark-outline" size={20} color={colors.orange} />
              <Text style={styles.infoText}>
                Depozito: <Text style={styles.bold}>{item.deposit > 0 ? money(item.deposit) : 'Yok'}</Text>
              </Text>
            </View>

            <Text style={styles.sectionTitle}>Açıklama</Text>
            <Text style={styles.paragraph}>{item.description}</Text>

            {item.rental_terms ? (
              <>
                <Text style={styles.sectionTitle}>Kiralama şartları</Text>
                <Text style={styles.paragraph}>{item.rental_terms}</Text>
              </>
            ) : null}

            <Text style={styles.sectionTitle}>Müsaitlik</Text>
            {booked.length === 0 ? (
              <Text style={styles.paragraph}>Şu an dolu görünen bir tarih yok.</Text>
            ) : (
              booked.map((r) => (
                <Text key={r.start_date + r.end_date} style={styles.paragraph}>
                  Dolu: {trDate(r.start_date)} – {trDate(r.end_date)}
                </Text>
              ))
            )}

            {item.profiles ? (
              <>
                <Text style={styles.sectionTitle}>İlan sahibi</Text>
                <View style={styles.owner}>
                  <View style={styles.avatar}>
                    <Ionicons name="person" size={22} color={colors.orange} />
                  </View>
                  <View style={{ flex: 1 }}>
                    <Text style={styles.ownerName}>{item.profiles.full_name ?? 'Kullanıcı'}</Text>
                    {item.profiles.is_verified ? (
                      <View style={styles.row}>
                        <Ionicons name="checkmark-circle" size={14} color={colors.orange} />
                        <Text style={styles.verified}>Doğrulanmış üye</Text>
                      </View>
                    ) : null}
                  </View>
                </View>
              </>
            ) : null}

            <View style={styles.note}>
              <Ionicons name="information-circle-outline" size={18} color={colors.textMuted} />
              <Text style={styles.noteText}>
                Kiralama talebi göndermek için giriş yapmak gerekecek. Giriş sistemi bir sonraki adımda eklenecek.
              </Text>
            </View>
          </View>
        </ScrollView>
      )}
    </View>
  );
}

const styles = StyleSheet.create({
  root: { flex: 1, backgroundColor: colors.background },
  back: {
    position: 'absolute',
    left: 12,
    zIndex: 10,
    width: 42,
    height: 42,
    borderRadius: 21,
    backgroundColor: colors.white,
    alignItems: 'center',
    justifyContent: 'center',
    elevation: 4,
  },
  center: { flex: 1, alignItems: 'center', justifyContent: 'center', padding: spacing.xl },
  errorTitle: { fontSize: 18, fontWeight: '700', color: colors.navy, marginBottom: spacing.sm },
  errorText: { fontSize: 13, color: colors.danger, textAlign: 'center', marginBottom: spacing.lg },
  retry: { backgroundColor: colors.orange, paddingHorizontal: spacing.xl, paddingVertical: spacing.md, borderRadius: radius.pill },
  retryText: { color: colors.white, fontWeight: '700' },
  noImage: { height: 220, backgroundColor: colors.border, alignItems: 'center', justifyContent: 'center' },
  counter: {
    position: 'absolute',
    right: 14,
    bottom: 14,
    backgroundColor: 'rgba(11,31,58,0.75)',
    borderRadius: radius.pill,
    paddingHorizontal: 12,
    paddingVertical: 4,
  },
  counterText: { color: colors.white, fontWeight: '700', fontSize: 13 },
  body: { padding: spacing.lg, width: '100%', maxWidth: 820, alignSelf: 'center' },
  tag: {
    alignSelf: 'flex-start',
    backgroundColor: colors.orangeSoft,
    paddingHorizontal: spacing.md,
    paddingVertical: 4,
    borderRadius: radius.pill,
    marginBottom: spacing.sm,
  },
  tagText: { color: colors.orange, fontWeight: '700', fontSize: 13 },
  title: { fontSize: 24, fontWeight: '800', color: colors.navy },
  row: { flexDirection: 'row', alignItems: 'center', gap: 4, marginTop: 6 },
  city: { fontSize: 14, color: colors.textMuted },
  priceRow: { flexDirection: 'row', flexWrap: 'wrap', gap: spacing.md, marginTop: spacing.lg },
  priceBox: {
    backgroundColor: colors.white,
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    paddingHorizontal: spacing.lg,
    paddingVertical: spacing.md,
    minWidth: 110,
  },
  priceLabel: { fontSize: 12, color: colors.textMuted, fontWeight: '600' },
  priceValue: { fontSize: 20, fontWeight: '800', color: colors.orange, marginTop: 2 },
  infoRow: { flexDirection: 'row', alignItems: 'center', gap: spacing.sm, marginTop: spacing.lg },
  infoText: { fontSize: 15, color: colors.navy },
  bold: { fontWeight: '800' },
  sectionTitle: { fontSize: 17, fontWeight: '800', color: colors.navy, marginTop: spacing.xl, marginBottom: spacing.sm },
  paragraph: { fontSize: 15, lineHeight: 22, color: colors.navy },
  owner: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: spacing.md,
    backgroundColor: colors.white,
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    padding: spacing.md,
  },
  avatar: {
    width: 44,
    height: 44,
    borderRadius: 22,
    backgroundColor: colors.orangeSoft,
    alignItems: 'center',
    justifyContent: 'center',
  },
  ownerName: { fontSize: 16, fontWeight: '700', color: colors.navy },
  verified: { fontSize: 13, color: colors.textMuted },
  note: {
    flexDirection: 'row',
    gap: spacing.sm,
    alignItems: 'flex-start',
    marginTop: spacing.xl,
    backgroundColor: colors.white,
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    padding: spacing.md,
  },
  noteText: { flex: 1, fontSize: 13, color: colors.textMuted, lineHeight: 19 },
});
EOF

echo "==> Mevcut dosyalar güncelleniyor"
python3 - <<'PY'
p1 = "src/app/(tabs)/index.tsx"
p2 = "src/lib/format.ts"
s = open(p1, encoding="utf-8").read()
f = open(p2, encoding="utf-8").read()

s = s.replace("import { useLocalSearchParams } from 'expo-router';",
              "import { useLocalSearchParams, useRouter } from 'expo-router';", 1)
s = s.replace("  const first = [...item.listing_images]",
              "  const router = useRouter();\n  const first = [...item.listing_images]", 1)
s = s.replace("      <View style={styles.card}>\n        {first ? (",
              "      <Pressable\n        onPress={() => router.push({ pathname: '/listing/[id]', params: { id: item.id } })}\n        style={styles.card}\n      >\n        {first ? (", 1)
s = s.replace("      </View>\n    </View>\n  );\n}\n\nexport default function ExploreScreen",
              "      </Pressable>\n    </View>\n  );\n}\n\nexport default function ExploreScreen", 1)
f = f.replace("function money(value: number): string {", "export function money(value: number): string {", 1)

open(p1, "w", encoding="utf-8").write(s)
open(p2, "w", encoding="utf-8").write(f)
print("OK")
PY

echo
echo "TAMAM. Detay ekranı eklendi. Uygulama kendiliğinden yenilenir (yenilenmezse dişli > Reload)."
