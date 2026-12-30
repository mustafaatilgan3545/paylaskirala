set -e
cd "$(dirname "$0")"
[ -d mobil ] || cd ..
touch .gitignore
for f in "b.sh" "mobil/.env" "node_modules/" "mobil/node_modules/" "*.zip"; do
  grep -qxF "$f" .gitignore || echo "$f" >> .gitignore
done
git rm -r --cached -q --ignore-unmatch b.sh mobil/.env
git add -A
git commit -q -m "PAYLAŞKİRALA: Keşfet, kategoriler ve ilan detayı" || echo "Kaydedilecek yeni değişiklik yok."
git push -q 2>/dev/null && echo "TAMAM: GitHub'a gönderildi." || echo "UYARI: GitHub'a gönderilemedi (bağlantı/yetki)."
echo "Kayıtlı (izlenen) gizli dosya sayısı:" $(git ls-files | grep -c -E '^(b\.sh|mobil/\.env)$' || true)