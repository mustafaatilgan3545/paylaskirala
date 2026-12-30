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
