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
import { useLocalSearchParams, useRouter } from 'expo-router';
import { Ionicons } from '@expo/vector-icons';
import { supabase } from '../../lib/supabase';
import { priceLabel } from '../../lib/format';
import { colors, radius, spacing } from '../../theme';
import type { Category, ListingRow } from '../../types';

function ListingCard({ item, cols }: { item: ListingRow; cols: number }) {
  const router = useRouter();
  const first = [...item.listing_images].sort((a, b) => a.sort_order - b.sort_order)[0];
  return (
    <View style={[styles.cardWrap, { width: `${100 / cols}%` as `${number}%` }]}>
      <Pressable
        onPress={() => router.push({ pathname: '/listing/[id]', params: { id: item.id } })}
        style={styles.card}
      >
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
      </Pressable>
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

  const chipsHeader = (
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
          ListHeaderComponent={chipsHeader}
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
  chipRow: { flexDirection: 'row', flexWrap: 'wrap', paddingHorizontal: spacing.lg, paddingVertical: spacing.md, gap: spacing.sm },
  chip: {
    overflow: 'hidden',
    textAlign: 'center',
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
  catRow: { flexDirection: 'row', flexWrap: 'wrap', gap: 8, paddingHorizontal: 10, paddingTop: 12, paddingBottom: 6 },
  catChip: { paddingHorizontal: 16, paddingVertical: 9, borderRadius: 999, backgroundColor: '#FFFFFF', borderWidth: 1, borderColor: '#E3E7ED' },
  catChipActive: { backgroundColor: '#FF6B1A', borderColor: '#FF6B1A' },
  catText: { fontSize: 14, fontWeight: '700', color: '#0B1F3A' },
  catTextActive: { color: '#FFFFFF' },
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
