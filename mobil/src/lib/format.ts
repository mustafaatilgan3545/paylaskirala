import type { ListingRow } from '../types';

export function money(value: number): string {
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
