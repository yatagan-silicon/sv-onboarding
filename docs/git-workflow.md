# Git İş Akışı Rehberi (Özet)

## 1. Depoyu İndirme (Sadece İlk Seferde)

GitHub'da **Code** sekmesi $\rightarrow$ **Code** butonu $\rightarrow$ **HTTPS** linkini kopyala ve terminalde çalıştır:

```bash
git clone <https-linki>
```

---

## 2. Yeni Göreve Başlarken

Her yeni görev (issue) öncesi önce `main` dalını güncelle, sonra yeni dal (branch) aç:

```bash
git branch                     # Mevcut dalları kontrol et
git switch main                # main dalına git
git pull origin main           # Uzak depodaki son güncellemeleri çek
git switch -c <branch-adi>     # Yeni dal oluştur ve içine geç
```

---

## 3. Değişiklikleri Kaydetme ve Gönderme

Çalışmanı tamamladıktan sonra sırasıyla uygula:

```bash
git status                     # Değişiklikleri gör (detaylı: git status -u)
git add <dosya1> <dosya2>      # Dosyaları staging area (index) alanına ekle
git status                     # Eklenen dosyaların yeşil olduğunu doğrula
git commit -m "commit mesajı"  # Yerel depoya (HEAD) kaydet
git push origin <branch-adi>   # Dalı GitHub'a gönder
```

---

## 4. Pull Request (PR) ve İnceleme (Review)

1. GitHub'da **Code** sekmesine git ve üstte çıkan **"Compare & pull request"** butonuna tıkla.
2. PR başlığını ilgili **issue başlığı** ile aynı yap.
3. Açıklamanın sonuna `Closes #<issue-no>` ekle (merge edilince issue otomatik kapanır).
4. Sağ paneldeki **Reviewers** kısmından inceleme iste.

**Değişiklik istenirse:** İlgili satırları düzeltip tekrar `git add`, `git commit` ve `git push origin <branch-adi>` adımlarını uygula.

---

## 5. Merge Sonrası Temizlik

PR onaylanıp merge edildikten sonra (uzak dal GitHub üzerinden silinir):

```bash
git switch main                # main dalına dön (değişikliklerin burada henüz görünmez, normal)
git pull origin main           # Merge edilen güncel halini çek
git branch -D <branch-adi>     # Eski yerel dalı sil
```

---

> **Not (İsteğe Bağlı):** Uzak depoda silinen dalların yerel bilgisayarındaki eski referanslarını temizlemek için ara sıra `git fetch --prune` komutunu çalıştırabilirsin.
