#!/usr/bin/env bash
# PAYLAŞKİRALA - Adım 2: Supabase bağlantısı, 5 sekme, Keşfet ve Kategoriler
# Bu dosya paylaskirala klasöründe çalıştırılır:  bash c.sh
set -e
cd mobil

echo "==> .env kontrol ediliyor"
if [ ! -f .env ]; then
  echo "HATA: mobil/.env dosyası yok. Önce onu oluşturun."
  exit 1
fi
if ! grep -q "EXPO_PUBLIC_SUPABASE_URL=https://" .env; then
  echo "HATA: .env içinde EXPO_PUBLIC_SUPABASE_URL satırı eksik ya da yanlış."
  exit 1
fi
if ! grep -q "EXPO_PUBLIC_SUPABASE_ANON_KEY=.\{20,\}" .env; then
  echo "HATA: .env içinde EXPO_PUBLIC_SUPABASE_ANON_KEY satırı eksik ya da anahtar boş."
  exit 1
fi
echo "OK .env"

echo "==> Paketler yükleniyor (1-3 dakika sürebilir)"
npx expo install @supabase/supabase-js @react-native-async-storage/async-storage react-native-url-polyfill @expo/vector-icons react-native-safe-area-context

echo "==> Eski örnek ekranlar temizleniyor"
rm -rf src/app src/components src/hooks src/constants
mkdir -p "src/app/(tabs)" src/components src/lib src/theme

echo "==> Dosyalar yazılıyor"

cat > src/theme/index.ts <<'EOF'
export const colors = {
  navy: '#0B1F3A',
  navyLight: '#16315A',
  orange: '#FF6B1A',
  orangeSoft: '#FFE9DC',
  white: '#FFFFFF',
  background: '#F6F7F9',
  border: '#E3E7ED',
  text: '#0B1F3A',
  textMuted: '#6B778C',
  danger: '#D93B3B',
};

export const spacing = { xs: 4, sm: 8, md: 12, lg: 16, xl: 24 };
export const radius = { sm: 8, md: 12, lg: 20, pill: 999 };
EOF

cat > src/lib/supabase.ts <<'EOF'
import 'react-native-url-polyfill/auto';
import AsyncStorage from '@react-native-async-storage/async-storage';
import { createClient } from '@supabase/supabase-js';

const url = process.env.EXPO_PUBLIC_SUPABASE_URL;
const anonKey = process.env.EXPO_PUBLIC_SUPABASE_ANON_KEY;

if (!url || !anonKey) {
  throw new Error('mobil/.env dosyasında Supabase adresi ve anahtarı tanımlı olmalı.');
}

export const supabase = createClient(url, anonKey, {
  auth: {
    storage: AsyncStorage,
    autoRefreshToken: true,
    persistSession: true,
    detectSessionInUrl: false,
  },
});
EOF

cat > src/types.ts <<'EOF'
export interface Category {
  id: string;
  name: string;
  slug: string;
  icon: string | null;
  parent_id: string | null;
  sort_order: number;
}

export interface ListingRow {
  id: string;
  title: string;
  city: string | null;
  price_daily: number | null;
  price_weekly: number | null;
  price_monthly: number | null;
  category_id: string;
  listing_images: { url: string; sort_order: number }[];
}
EOF

cat > src/lib/format.ts <<'EOF'
import type { ListingRow } from '../types';

function money(value: number): string {
  return '₺' + Math.round(Number(value)).toString().replace(/\B(?=(\d{3})+(?!\d))/g, '.');
}

export function priceLabel(
  l: Pick<ListingRow, 'price_daily' | 'price_weekly' | 'price_monthly'>
): string {
  if (l.price_daily != null) return money(l.price_daily) + ' / gün';
  if (l.price_weekly != null) return money(l.price_weekly) + ' / hafta';
  if (l.price_monthly != null) return money(l.price_monthly) + ' / ay';
  return 'Fiyat belirtilmemiş';
}
EOF

cat > src/components/ComingSoon.tsx <<'EOF'
import { StyleSheet, Text, View } from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { colors, spacing } from '../theme';

type Props = { title: string; text: string; icon: keyof typeof Ionicons.glyphMap };

export default function ComingSoon({ title, text, icon }: Props) {
  return (
    <View style={styles.root}>
      <View style={styles.circle}>
        <Ionicons name={icon} size={34} color={colors.orange} />
      </View>
      <Text style={styles.title}>{title}</Text>
      <Text style={styles.text}>{text}</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  root: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: colors.background,
    padding: spacing.xl,
  },
  circle: {
    width: 76,
    height: 76,
    borderRadius: 38,
    backgroundColor: colors.orangeSoft,
    alignItems: 'center',
    justifyContent: 'center',
    marginBottom: spacing.lg,
  },
  title: { fontSize: 22, fontWeight: '700', color: colors.navy, marginBottom: spacing.sm },
  text: { fontSize: 15, color: colors.textMuted, textAlign: 'center', maxWidth: 420 },
});
EOF

cat > src/app/_layout.tsx <<'EOF'
import { Stack } from 'expo-router';
import { StatusBar } from 'expo-status-bar';

export default function RootLayout() {
  return (
    <>
      <StatusBar style="light" />
      <Stack screenOptions={{ headerShown: false }} />
    </>
  );
}
EOF

cat > "src/app/(tabs)/_layout.tsx" <<'EOF'
import { Tabs } from 'expo-router';
import { Ionicons } from '@expo/vector-icons';
import { colors } from '../../theme';

type IconName = keyof typeof Ionicons.glyphMap;

function tabIcon(active: IconName, inactive: IconName) {
  return ({ color, size, focused }: { color: string; size: number; focused: boolean }) => (
    <Ionicons name={focused ? active : inactive} size={size} color={color} />
  );
}

export default function TabsLayout() {
  return (
    <Tabs
      screenOptions={{
        headerShown: false,
        tabBarActiveTintColor: colors.orange,
        tabBarInactiveTintColor: colors.textMuted,
        tabBarStyle: { backgroundColor: colors.white, borderTopColor: colors.border },
        tabBarLabelStyle: { fontSize: 12, fontWeight: '600' },
      }}
    >
      <Tabs.Screen name="index" options={{ title: 'Keşfet', tabBarIcon: tabIcon('compass', 'compass-outline') }} />
      <Tabs.Screen name="categories" options={{ title: 'Kategoriler', tabBarIcon: tabIcon('grid', 'grid-outline') }} />
      <Tabs.Screen name="create" options={{ title: 'İlan Ver', tabBarIcon: tabIcon('add-circle', 'add-circle-outline') }} />
      <Tabs.Screen name="messages" options={{ title: 'Mesajlar', tabBarIcon: tabIcon('chatbubbles', 'chatbubbles-outline') }} />
      <Tabs.Screen name="profile" options={{ title: 'Profil', tabBarIcon: tabIcon('person', 'person-outline') }} />
    </Tabs>
  );
}
EOF

cat > "src/app/(tabs)/index.tsx" <<'EOF'
import { useCallback, useEffect, useMemo, useState } from 'react';
import {
  ActivityIndicator,
  FlatList,
  Image,
  Pressable,
  RefreshControl,
  ScrollView,
  StyleSheet,
  Text,
  TextInput,
  useWindowDimensions,
  View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useLocalSearchParams } from 'expo-router';
import { Ionicons } from '@expo/vector-icons';
import { supabase } from '../../lib/supabase';
import { priceLabel } from '../../lib/format';
import { colors, radius, spacing } from '../../theme';
import type { Category, ListingRow } from '../../types';

function ListingCard({ item, cols }: { item: ListingRow; cols: number }) {
  const first = [...item.listing_images].sort((a, b) => a.sort_order - b.sort_order)[0];
  return (
    <View style={[styles.cardWrap, { width: `${100 / cols}%` as `${number}%` }]}>
      <View style={styles.card}>
        {first ? (
          <Image source={{ uri: first.url }} style={styles.image} />
        ) : (
          <View style={[styles.image, styles.imageEmpty]}>
            <Ionicons name="image-outline" size={32} color={colors.textMuted} />
          </View>
        )}
        <View style={styles.cardBody}>
          <Text numberOfLines={2} style={styles.cardTitle}>
            {item.title}
          </Text>
          {item.city ? (
            <View style={styles.cityRow}>
              <Ionicons name="location-outline" size={14} color={colors.textMuted} />
              <Text style={styles.cardCity}>{item.city}</Text>
            </View>
          ) : null}
          <Text style={styles.cardPrice}>{priceLabel(item)}</Text>
        </View>
      </View>
    </View>
  );
}

export default function ExploreScreen() {
  const { cat } = useLocalSearchParams<{ cat?: string }>();
  const { width } = useWindowDimensions();
  const cols = Math.max(2, Math.floor(width / 240));

  const [listings, setListings] = useState<ListingRow[]>([]);
  const [categories, setCategories] = useState<Category[]>([]);
  const [selected, setSelected] = useState<string | null>(null);
  const [query, setQuery] = useState('');
  const [loading, setLoading] = useState(true);
  const [refreshing, setRefreshing] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(async () => {
    setError(null);
    const [l, c] = await Promise.all([
      supabase
        .from('listings')
        .select('id,title,city,price_daily,price_weekly,price_monthly,category_id,listing_images(url,sort_order)')
        .eq('status', 'active')
        .order('created_at', { ascending: false }),
      supabase.from('categories').select('id,name,slug,icon,parent_id,sort_order').order('sort_order'),
    ]);
    const err = l.error ?? c.error;
    if (err) {
      setError(err.message);
    } else {
      setListings((l.data ?? []) as unknown as ListingRow[]);
      setCategories((c.data ?? []) as unknown as Category[]);
    }
    setLoading(false);
    setRefreshing(false);
  }, []);

  useEffect(() => {
    load();
  }, [load]);

  useEffect(() => {
    if (cat) setSelected(cat);
  }, [cat]);

  const tops = useMemo(() => categories.filter((c) => !c.parent_id), [categories]);

  const selectedTop = useMemo(() => {
    if (!selected) return null;
    const c = categories.find((x) => x.id === selected);
    return c?.parent_id ?? selected;
  }, [selected, categories]);

  const allowedIds = useMemo(() => {
    if (!selected) return null;
    const ids = new Set<string>([selected]);
    categories.filter((c) => c.parent_id === selected).forEach((c) => ids.add(c.id));
    return ids;
  }, [selected, categories]);

  const visible = useMemo(() => {
    const q = query.trim().toLowerCase();
    return listings.filter(
      (l) => (!allowedIds || allowedIds.has(l.category_id)) && (!q || l.title.toLowerCase().includes(q))
    );
  }, [listings, allowedIds, query]);

  return (
    <View style={styles.root}>
      <SafeAreaView edges={['top']} style={styles.header}>
        <Text style={styles.brand}>PAYLAŞKİRALA</Text>
        <Text style={styles.headline}>İhtiyacın olanı satın almadan kirala</Text>
        <View style={styles.searchBox}>
          <Ionicons name="search" size={18} color={colors.textMuted} />
          <TextInput
            value={query}
            onChangeText={setQuery}
            placeholder="Ne kiralamak istiyorsun?"
            placeholderTextColor={colors.textMuted}
            style={styles.searchInput}
            returnKeyType="search"
          />
          {query ? (
            <Pressable onPress={() => setQuery('')} hitSlop={10}>
              <Ionicons name="close-circle" size={18} color={colors.textMuted} />
            </Pressable>
          ) : null}
        </View>
      </SafeAreaView>

      <ScrollView horizontal showsHorizontalScrollIndicator={false} style={styles.chipScroll} contentContainerStyle={styles.chipRow}>
        <Pressable onPress={() => setSelected(null)} style={[styles.chip, !selected && styles.chipActive]}>
          <Text style={[styles.chipText, !selected && styles.chipTextActive]}>Tümü</Text>
        </Pressable>
        {tops.map((c) => {
          const active = selectedTop === c.id;
          return (
            <Pressable key={c.id} onPress={() => setSelected(c.id)} style={[styles.chip, active && styles.chipActive]}>
              <Text style={[styles.chipText, active && styles.chipTextActive]}>{c.name}</Text>
            </Pressable>
          );
        })}
      </ScrollView>

      {loading ? (
        <ActivityIndicator style={styles.center} size="large" color={colors.orange} />
      ) : error ? (
        <View style={styles.center}>
          <Text style={styles.errorTitle}>İlanlar yüklenemedi</Text>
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
        <FlatList
          key={cols}
          numColumns={cols}
          data={visible}
          keyExtractor={(item) => item.id}
          renderItem={({ item }) => <ListingCard item={item} cols={cols} />}
          contentContainerStyle={styles.list}
          refreshControl={
            <RefreshControl
              refreshing={refreshing}
              onRefresh={() => {
                setRefreshing(true);
                load();
              }}
              tintColor={colors.orange}
            />
          }
          ListEmptyComponent={<Text style={styles.empty}>Bu filtreyle eşleşen ilan bulunamadı.</Text>}
        />
      )}
    </View>
  );
}

const styles = StyleSheet.create({
  root: { flex: 1, backgroundColor: colors.background },
  header: {
    backgroundColor: colors.navy,
    paddingHorizontal: spacing.lg,
    paddingBottom: spacing.lg,
    borderBottomLeftRadius: radius.lg,
    borderBottomRightRadius: radius.lg,
  },
  brand: { color: colors.orange, fontWeight: '800', letterSpacing: 2, fontSize: 13, marginTop: spacing.sm },
  headline: { color: colors.white, fontSize: 22, fontWeight: '700', marginVertical: spacing.md },
  searchBox: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: colors.white,
    borderRadius: radius.pill,
    paddingHorizontal: spacing.lg,
    height: 48,
    gap: spacing.sm,
  },
  searchInput: { flex: 1, fontSize: 15, color: colors.text },
  chipScroll: { flexGrow: 0 },
  chipRow: { paddingHorizontal: spacing.lg, paddingVertical: spacing.md, gap: spacing.sm },
  chip: {
    paddingHorizontal: spacing.lg,
    paddingVertical: spacing.sm,
    borderRadius: radius.pill,
    backgroundColor: colors.white,
    borderWidth: 1,
    borderColor: colors.border,
  },
  chipActive: { backgroundColor: colors.orange, borderColor: colors.orange },
  chipText: { color: colors.navy, fontWeight: '600', fontSize: 14 },
  chipTextActive: { color: colors.white },
  list: { paddingHorizontal: spacing.sm, paddingBottom: spacing.xl },
  cardWrap: { padding: 6 },
  card: {
    backgroundColor: colors.white,
    borderRadius: radius.md,
    overflow: 'hidden',
    borderWidth: 1,
    borderColor: colors.border,
  },
  image: { width: '100%', height: 150, backgroundColor: colors.border },
  imageEmpty: { alignItems: 'center', justifyContent: 'center' },
  cardBody: { padding: spacing.md, gap: 4 },
  cardTitle: { fontSize: 15, fontWeight: '700', color: colors.navy },
  cityRow: { flexDirection: 'row', alignItems: 'center', gap: 2 },
  cardCity: { fontSize: 13, color: colors.textMuted },
  cardPrice: { fontSize: 15, fontWeight: '800', color: colors.orange, marginTop: 2 },
  center: { flex: 1, alignItems: 'center', justifyContent: 'center', padding: spacing.xl },
  errorTitle: { fontSize: 18, fontWeight: '700', color: colors.navy, marginBottom: spacing.sm },
  errorText: { fontSize: 13, color: colors.danger, textAlign: 'center', marginBottom: spacing.lg },
  retry: { backgroundColor: colors.orange, paddingHorizontal: spacing.xl, paddingVertical: spacing.md, borderRadius: radius.pill },
  retryText: { color: colors.white, fontWeight: '700' },
  empty: { textAlign: 'center', color: colors.textMuted, marginTop: spacing.xl, fontSize: 15 },
});
EOF

cat > "src/app/(tabs)/categories.tsx" <<'EOF'
import { useCallback, useEffect, useState } from 'react';
import { ActivityIndicator, Pressable, RefreshControl, ScrollView, StyleSheet, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useRouter } from 'expo-router';
import { Ionicons } from '@expo/vector-icons';
import { supabase } from '../../lib/supabase';
import { colors, radius, spacing } from '../../theme';
import type { Category } from '../../types';

export default function CategoriesScreen() {
  const router = useRouter();
  const [cats, setCats] = useState<Category[]>([]);
  const [loading, setLoading] = useState(true);
  const [refreshing, setRefreshing] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(async () => {
    setError(null);
    const { data, error: err } = await supabase
      .from('categories')
      .select('id,name,slug,icon,parent_id,sort_order')
      .order('sort_order');
    if (err) setError(err.message);
    else setCats((data ?? []) as unknown as Category[]);
    setLoading(false);
    setRefreshing(false);
  }, []);

  useEffect(() => {
    load();
  }, [load]);

  const openCategory = (id: string) => {
    router.navigate({ pathname: '/', params: { cat: id } });
  };

  const tops = cats.filter((c) => !c.parent_id);

  return (
    <View style={styles.root}>
      <SafeAreaView edges={['top']} style={styles.header}>
        <Text style={styles.title}>Kategoriler</Text>
        <Text style={styles.subtitle}>Kiralamak istediğin alanı seç</Text>
      </SafeAreaView>

      {loading ? (
        <ActivityIndicator style={styles.center} size="large" color={colors.orange} />
      ) : error ? (
        <View style={styles.center}>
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
        <ScrollView
          contentContainerStyle={styles.content}
          refreshControl={
            <RefreshControl
              refreshing={refreshing}
              onRefresh={() => {
                setRefreshing(true);
                load();
              }}
              tintColor={colors.orange}
            />
          }
        >
          {tops.map((top) => {
            const kids = cats.filter((c) => c.parent_id === top.id);
            const icon = (top.icon ?? 'apps') as keyof typeof Ionicons.glyphMap;
            return (
              <View key={top.id} style={styles.card}>
                <Pressable onPress={() => openCategory(top.id)} style={styles.cardHead}>
                  <View style={styles.iconCircle}>
                    <Ionicons name={icon in Ionicons.glyphMap ? icon : 'apps'} size={22} color={colors.orange} />
                  </View>
                  <Text style={styles.cardTitle}>{top.name}</Text>
                  <Ionicons name="chevron-forward" size={20} color={colors.textMuted} />
                </Pressable>
                {kids.length > 0 ? (
                  <View style={styles.kidRow}>
                    {kids.map((k) => (
                      <Pressable key={k.id} onPress={() => openCategory(k.id)} style={styles.kidChip}>
                        <Text style={styles.kidText}>{k.name}</Text>
                      </Pressable>
                    ))}
                  </View>
                ) : null}
              </View>
            );
          })}
        </ScrollView>
      )}
    </View>
  );
}

const styles = StyleSheet.create({
  root: { flex: 1, backgroundColor: colors.background },
  header: {
    backgroundColor: colors.navy,
    paddingHorizontal: spacing.lg,
    paddingBottom: spacing.lg,
    borderBottomLeftRadius: radius.lg,
    borderBottomRightRadius: radius.lg,
  },
  title: { color: colors.white, fontSize: 26, fontWeight: '800', marginTop: spacing.md },
  subtitle: { color: '#B8C4D9', fontSize: 14, marginTop: 4 },
  content: { padding: spacing.lg, gap: spacing.md },
  card: {
    backgroundColor: colors.white,
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.border,
    padding: spacing.lg,
  },
  cardHead: { flexDirection: 'row', alignItems: 'center', gap: spacing.md },
  iconCircle: {
    width: 44,
    height: 44,
    borderRadius: 22,
    backgroundColor: colors.orangeSoft,
    alignItems: 'center',
    justifyContent: 'center',
  },
  cardTitle: { flex: 1, fontSize: 17, fontWeight: '700', color: colors.navy },
  kidRow: { flexDirection: 'row', flexWrap: 'wrap', gap: spacing.sm, marginTop: spacing.md },
  kidChip: {
    paddingHorizontal: spacing.md,
    paddingVertical: 6,
    borderRadius: radius.pill,
    backgroundColor: colors.background,
    borderWidth: 1,
    borderColor: colors.border,
  },
  kidText: { fontSize: 13, color: colors.navy, fontWeight: '600' },
  center: { flex: 1, alignItems: 'center', justifyContent: 'center', padding: spacing.xl },
  errorText: { color: colors.danger, textAlign: 'center', marginBottom: spacing.lg },
  retry: { backgroundColor: colors.orange, paddingHorizontal: spacing.xl, paddingVertical: spacing.md, borderRadius: radius.pill },
  retryText: { color: colors.white, fontWeight: '700' },
});
EOF

cat > "src/app/(tabs)/create.tsx" <<'EOF'
import ComingSoon from '../../components/ComingSoon';

export default function CreateScreen() {
  return (
    <ComingSoon
      icon="add-circle-outline"
      title="İlan Ver"
      text="İlan verme formu, giriş sistemiyle birlikte sonraki adımlarda eklenecek."
    />
  );
}
EOF

cat > "src/app/(tabs)/messages.tsx" <<'EOF'
import ComingSoon from '../../components/ComingSoon';

export default function MessagesScreen() {
  return (
    <ComingSoon
      icon="chatbubbles-outline"
      title="Mesajlar"
      text="Uygulama içi mesajlaşma, giriş sistemi hazır olunca eklenecek."
    />
  );
}
EOF

cat > "src/app/(tabs)/profile.tsx" <<'EOF'
import ComingSoon from '../../components/ComingSoon';

export default function ProfileScreen() {
  return (
    <ComingSoon
      icon="person-outline"
      title="Profil"
      text="Üyelik, giriş ve profil ayarları bir sonraki adımda eklenecek."
    />
  );
}
EOF

echo
echo "TAMAM. Dosyalar yazıldı. Şimdi sunucuyu yeniden başlatın:  bash b.sh"