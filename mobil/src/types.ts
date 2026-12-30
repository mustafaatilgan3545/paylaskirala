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
