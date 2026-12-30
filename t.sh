set -e
cd "$(dirname "$0")"
[ -d mobil ] || cd ..
f="mobil/src/app/listing/[id].tsx"
if ! grep -q "profiles(full_name,is_verified)" "$f"; then
  echo "HATA: aranan satır bulunamadı (zaten düzeltilmiş olabilir), değişiklik yapılmadı."
  exit 1
fi
sed -i 's/profiles(full_name,is_verified)/profiles!listings_owner_id_fkey(full_name,is_verified)/' "$f"
echo "TAMAM: ilan sahibi sorgusu düzeltildi."