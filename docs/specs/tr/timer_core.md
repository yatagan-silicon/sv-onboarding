# `timer_core` Tasarım Spesifikasyonu ve Doğrulama Planı

> **Dil / Language:** Türkçe | [English](../en/timer_core.md)

## 1. Genel Bakış

`timer_core`; otomatik yeniden yükleme kaydedicisine (`arr`), senkron sayaç temizlemeye (`clr`) ve senkron temizlemeli (`evc`) bağımsız bir taşma/alt-taşma olay sayacına sahip, veri yolundan bağımsız 32-bit çift yönlü bir donanım zamanlayıcısıdır.

## 2. Port Arayüzü

| Sinyal | Yön | Genişlik | Açıklama |
| :--- | :---: | :---: | :--- |
| `clk` | `input` | 1 | Sistem saat sinyali (yükselen kenar tetiklemeli) |
| `rst_n` | `input` | 1 | Asenkron aktif-düşük reset (`count <= 0`, `events <= 0`) |
| `en` | `input` | 1 | Zamanlayıcı etkinleştirme (`1`: sayma aktif, `0`: mevcut durumu koru) |
| `up` | `input` | 1 | Sayma yönü (`1`: yukarı sayma, `0`: aşağı sayma) |
| `clr` | `input` | 1 | `count` için senkron temizleme (`count <= 0`, o çevrimde olay artışını engeller) |
| `evc` | `input` | 1 | `events` için senkron temizleme (`events <= 0`) |
| `arr` | `input` | 32 | Otomatik yeniden yükleme değeri (üst taşma / alt-taşma sarma sınırı) |
| `count` | `output` | 32 | Mevcut 32-bit zamanlayıcı değeri |
| `events` | `output` | 32 | Son reset veya `evc` işleminden beri gerçekleşen toplam taşma/alt-taşma sayısı |

## 3. İşlevsel Kurallar ve Öncelik Hiyerarşisi

### `count` Güncelleme Önceliği (`rst_n > clr > en`)
1. **`!rst_n` (Asenkron):** Anında `count <= 32'd0` yapar.
2. **`clr` (Senkron):** `posedge clk` anında `en` değerinden bağımsız olarak `count <= 32'd0` yapar. `events` sayacını **temizlemez**, ancak o çevrimde olay artışını engeller.
3. **`en == 1` (Senkron):**
   * **Yukarı sayma (`up == 1`):** `count == arr` ise `32'd0` değerine sarar; aksi hâlde `count <= count + 32'd1`.
   * **Aşağı sayma (`up == 0`):** `count == 32'd0` ise `arr` değerine sarar; aksi hâlde `count <= count - 32'd1`.
4. **`en == 0`:** `count` değerini korur.

### `events` Güncelleme Önceliği (`rst_n > evc > rollover/underflow`)
1. **`!rst_n` (Asenkron):** Anında `events <= 32'd0` yapar.
2. **`evc` (Senkron):** `posedge clk` anında `en` değerinden bağımsız olarak `events <= 32'd0` yapar ve aynı saat kenarındaki taşma/alt-taşma artışını ezer.
3. **`en == 1 && !clr` (Senkron):** Sarma gerçekleştiğinde `events <= events + 32'd1` yapar:
   * `up == 1` ve `count == arr`
   * `up == 0` ve `count == 32'd0`

### Uç Durum Politikaları
* **Reset sonrası aşağı sayma:** `count` reset sonrası `0` olduğundan, aşağı saymayı etkinleştirmek (`up == 0, en == 1`) ilk saat kenarında `0 -> arr` sarımı yapar ve `events` değerini `1` yapar.
* **`arr == 0`:** Etkin olan her saat çevrimi bir sarma tetikler (her iki yönde de `count` `0` kalır ve `events` her çevrimde `1` artar).

## 4. Doğrulama Planı (vPlan)

Kendi kendini doğrulayan testbench (`tb_timer_core.sv`), tüm testler başarılı olduğunda `PASS` yazdırmalı ve herhangi bir uyuşmazlıkta `$fatal(1, ...)` ile sonlanmalıdır.

### Temel Senaryolar (PR Merge İçin Zorunlu)

| ID | Senaryo | Temel Kontrol |
| :---: | :--- | :--- |
| 01 | Devre dışı iken asenkron reset (`en = 0`) | `rst_n = 0` olduğunda saat kenarı olmadan `count` ve `events` anında temizlenir |
| 02 | Etkin iken asenkron reset (`en = 1`) | `rst_n = 0` olduğunda saat kenarı olmadan `count` ve `events` anında temizlenir |
| 03 | Saat kenarları boyunca reset'in aktif tutulması | `en = 1` ve yükselen saat kenarlarına rağmen çıkışlar `0` kalır |
| 04 | Yukarı sayma ve taşma (`up = 1`) | `0 -> arr -> 0` sayar, sarmada `events` artar |
| 05 | Aşağı sayma ve alt-taşma (`up = 0`) | İlk kenarda `0 -> arr` sarar, `0`'a sayar, her sarmada `events` artar |
| 06 | Çalışma anında yön değişimi (`up: 1 -> 0`) | Sayım kaybı veya hatalı olay olmadan temizce tersine döner |
| 07 | Sayım ortasında duraklatma (`en = 0`) | Birden fazla saat kenarı boyunca `count` ve `events` sabit kalır |
| 08 | Taşma sınırında duraklatma (`count == arr`) | `en = 0` iken ne sarma olur ne de `events` artar |
| 09 | Etkin iken senkron `clr` (`en = 1`) | `posedge clk` öncesi temizlenmez; saat kenarında `count` `0` olur |
| 10 | Devre dışı iken senkron `clr` (`en = 0`) | `en = 0` iken bile `posedge clk` anında `count` `0` olur |
| 12 | Etkin iken senkron `evc` (`en = 1`) | `count` saymaya devam ederken `posedge clk` anında `events` `0` olur |
| 13 | Devre dışı iken senkron `evc` (`en = 0`) | `count` duraklatılmış kalırken `posedge clk` anında `events` `0` olur |

### Öncelik ve Uç Durum Senaryoları (Tam Doğrulama)

| ID | Senaryo | Temel Kontrol |
| :---: | :--- | :--- |
| 11 | Taşma sınırında `clr` önceliği | `count == arr` iken `clr = 1`, `count`'ı `0` yapar ve `events` artışını **engeller** |
| 14 | Taşma sınırında `evc` önceliği | `count == arr` ve `events > 0` iken `evc = 1`, `count` `0`'a sararken `events`'i `0` yapar |
| 15 | Yukarı sayma modunda `arr = 0` (`up = 1`) | `count` `0` kalır, `events` her çevrimde artar |
| 16 | Aşağı sayma modunda `arr = 0` (`up = 0`) | `count` `0` kalır, `events` her çevrimde artar |

## 5. Yerel Doğrulama Komutları

[`CONTRIBUTING.md`](../../../CONTRIBUTING.md) dosyasındaki standart akışı takip edin:

```bash
verilator --lint-only -Wall timer_core.sv
iverilog -g2012 -o timer_core.vvp timer_core.sv tb_timer_core.sv
vvp timer_core.vvp
```