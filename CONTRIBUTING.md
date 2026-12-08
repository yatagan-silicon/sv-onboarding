# Katkı Rehberi (Contributing Guide)

Bu doküman, bu repodaki tüm Git iş akışı ve simülasyon standartları için tek referans kaynağıdır. Repoya katkıda bulunurken lütfen aşağıdaki standartları takip edin.

## Dil Kuralları

* **İngilizce:** Branch isimleri, commit mesajları, Issue başlıkları, PR başlıkları ve kod.
* **Türkçe:** Issue açıklamaları ve PR açıklamaları.

## İzin Verilen Tipler (Types)

Aşağıdaki tipler **branch isimleri, commit mesajları, Issue başlıkları ve PR başlıkları** genelinde ortak olarak kullanılır:

| Tip | Kullanım Alanı |
| ----- | ----- |
| `feat` | Yeni bir özellik veya modül (testbench aynı çalışma içinde yer alsa bile) |
| `fix` | Hata düzeltmeleri |
| `test` | Yalnızca testbench değişiklikleri (yeni test senaryoları ekleme, doğrulamayı iyileştirme vb.) |
| `refactor` | Davranışı değiştirmeden kod yapısını düzenleme |
| `docs` | Yalnızca dokümantasyon değişiklikleri |
| `chore` | Araçlar (tooling), `.gitignore` veya repo yapılandırması |
| `style` | Formatlama, boşluk veya lint temizliği |

## Branch İsimlendirme

`main` branch'ine doğrudan push yapılmaz. Her görev için aşağıdaki şablona uygun yeni bir branch açılır:

* **Bağlı bir Issue varsa:** `type/issueNumber-simple-description` (ör. `feat/12-mux2-rtl`)
* **Bağlı bir Issue yoksa:** `type/simple-description` (ör. `docs/add-contributing`)

> **Not:** Tek bir branch birden fazla commit içerebilir.

## Commit Mesajları (Conventional Commits)

Tüm commit mesajları aşağıdaki formatta olmalıdır:

```text
type(scope): description
```

Örnekler:

* `feat(mux2): add 2-to-1 mux RTL and self-checking testbench`
* `test(mux2): add edge case checks to mux2 testbench`
* `fix(mux2): resolve trailing newline lint warning`
* `docs(repo): add contributing guide and simulation workflow`

* **Tek commit'li branch:** Branch'inizde yalnızca tek bir commit varsa, bağlı Issue/PR başlığı ile aynı mesajı kullanın.
* **Çok commit'li branch:** Her mantıksal adım için anlaşılır ve formata uygun ayrı commit mesajları yazın.

## Issue ve PR Başlık Kuralları

Hem Issue başlıkları hem de PR başlıkları commit mesajı formatını izlemelidir:

```text
type(scope): description
```

* **Issue Başlığı Örneği:** `feat(mux2): implement 2-to-1 mux and testbench`
* **PR Başlığı Örneği:** `feat(mux2): implement 2-to-1 mux and testbench`

> **Not:** Bir PR mevcut bir Issue'yu çözüyorsa, PR başlığı ilgili Issue başlığı ile aynı olmalıdır.

## Yerel Doğrulama ve Simülasyon Akışı

PR açmadan önce aşağıdaki lint ve simülasyon adımlarını yerelde çalıştırın:

```bash
# 1. Verilator ile lint kontrolü (uyarı/hata olmamalı)
verilator --lint-only -Wall <module>.sv

# 2. Icarus Verilog ile modül ve testbench derleme
iverilog -g2012 -o sim.vvp <module>.sv tb_<module>.sv

# 3. Simülasyonu çalıştırma (PASS çıktısı ve .vcd dosyası üretir)
vvp sim.vvp

# 4. Dalga formunu inceleme (Linux / Windows - GTKWave)
gtkwave <module>.vcd

# 4. Dalga formunu inceleme (macOS - Surfer)
surfer <module>.vcd
```

### PR Öncesi Kontrol Listesi

* [ ] `verilator --lint-only -Wall` temiz geçiyor (dosyaların sonunda boş satır / trailing newline mevcut).
* [ ] `vvp sim.vvp` tüm test senaryolarından `PASS` ile geçiyor.
* [ ] Üretilen geçici dosyalar (`*.vvp`, `*.vcd`) commit edilmedi.
* [ ] PR başlığı İngilizce (`type(scope): description`, bağlı bir Issue varsa onunla aynı) ve açıklaması Türkçe yazıldı.