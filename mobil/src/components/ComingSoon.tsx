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
