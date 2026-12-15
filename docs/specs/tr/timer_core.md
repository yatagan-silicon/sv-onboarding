# `timer_core` Tasarım Spesifikasyonu ve Doğrulama Planı

> **Dil / Language:** Türkçe | [English](../en/timer_core.md)

## 1. Genel Bakış

`timer_core`, ileride bir SoC veri yolu sarmalayıcısının (ör. AXI-Lite veya APB) altına yerleştirilmek üzere tasarlanmış, veri yolundan bağımsız (bus-agnostic) 32-bit çift yönlü bir donanım zamanlayıcısıdır. Yapılandırılabilir otomatik yeniden yükleme sınırına (`arr`) göre yukarı ve aşağı saymayı destekler, taşma (rollover) ve alt-taşma (underflow) durumlarını bağımsız bir `events` sayacında takip eder; ayrıca asenkron sıfırlama (`rst_n`) ile her iki sayaç için bağımsız senkron temizleme kontrolleri (`clr`, `evc`) sunar.

## 2. Port Arayüzü

| Sinyal | Yön | Genişlik | Açıklama |
| :--- | :---: | :---: | :--- |
| `clk` | `input` | 1 | Sistem saat sinyali (yükselen kenar / rising-edge tetiklemeli) |
| `rst_n` | `input` | 1 | Asenkron aktif-düşük sıfırlama (`count <= 0`, `events <= 0`) |
| `en` | `input` | 1 | Zamanlayıcı etkinleştirme (`1`: sayma aktif, `0`: mevcut durumu koru) |
| `up` | `input` | 1 | Sayma yönü (`1`: yukarı sayma, `0`: aşağı sayma) |
| `clr` | `input` | 1 | `count` için senkron temizleme (`count <= 0`, o çevrimde `events` artışını engeller) |
| `evc` | `input` | 1 | `events` için senkron temizleme (`events <= 0`) |
| `arr` | `input` | 32 | Otomatik yeniden yükleme değeri (üst taşma / alt-taşma sınırı) |
| `count` | `output` | 32 | Mevcut 32-bit zamanlayıcı değeri |
| `events` | `output` | 32 | Son sıfırlama veya `evc` işleminden bu yana gerçekleşen toplam taşma/alt-taşma sayısı |

## 3. İşlevsel Kurallar ve Öncelik Hiyerarşisi

### `count` Güncelleme Önceliği (`rst_n > clr > en`)
1. **`!rst_n` (Asenkron):** Saat kenarını beklemeden `count <= 32'd0` yapar.
2. **`clr` (Senkron):** `posedge clk` anında `en` değerinden bağımsız olarak `count <= 32'd0` yapar. `events` sayacını **sıfırlamaz**, ancak o saat çevriminde yeni bir olay artışı olmasını engeller.
3. **`en == 1` (Senkron):**
   * **Yukarı sayma (`up == 1`):** `count == arr` ise `32'd0` değerine sarar; aksi hâlde `count <= count + 32'd1`.
   * **Aşağı sayma (`up == 0`):** `count == 32'd0` ise `arr` değerine sarar; aksi hâlde `count <= count - 32'd1`.
4. **`en == 0`:** `count` mevcut değerini korur.

### `events` Güncelleme Önceliği (`rst_n > evc > rollover/underflow`)
1. **`!rst_n` (Asenkron):** Saat kenarını beklemeden `events <= 32'd0` yapar.
2. **`evc` (Senkron):** `posedge clk` anında `en` değerinden bağımsız olarak `events <= 32'd0` yapar ve aynı saat kenarındaki taşma/alt-taşma artışını ezer.
3. **`en == 1 && !clr` (Senkron):** Aşağıdaki sarma (wrap) durumlarından biri gerçekleştiğinde `events <= events + 32'd1` yapılır:
   * `up == 1` ve `count == arr`
   * `up == 0` ve `count == 32'd0`

### Uç Durum (Edge-Case) Politikaları
* **Reset sonrası aşağı sayma:** `count` sıfırlama sonrası `0` olduğu için, aşağı sayma etkinleştirildiğinde (`up == 0, en == 1`) ilk saat kenarında `0 -> arr` sarımı gerçekleşir ve `events` değeri `1` olur.
* **`arr == 0`:** `en == 1` olan her saat çevriminde sarma gerçekleşir (her iki yönde de `count` `0` kalır ve `events` her çevrimde `1` artar).

## 4. Doğrulama Planı (Verification Plan / vPlan)

Kendi kendini doğrulayan testbench (`tb_timer_core.sv`), tüm senaryolar geçtiğinde `PASS` yazdırmalı, herhangi bir uyuşmazlıkta `$fatal(1, ...)` ile simülasyonu hata koduyla sonlandırmalıdır.

### Temel Senaryolar (PR Merge İçin Zorunlu)

| ID | Senaryo | Temel Kontrol |
| :---: | :--- | :--- |
| 01 | Devre dışı iken asenkron reset (`en = 0`) | `rst_n = 0` olduğunda saat kenarı beklenmeden `count` ve `events` anında `0` olur |
| 02 | Etkin iken asenkron reset (`en = 1`) | `rst_n = 0` olduğunda saat kenarı beklenmeden `count` ve `events` anında `0` olur |
| 03 | Saat kenarları boyunca reset'in aktif tutulması | `en = 1` ve yükselen saat kenarlarına rağmen çıkışlar `0` kalır |
| 04 | Yukarı sayma ve taşma (`up = 1`) | `0 -> arr -> 0` şeklinde sayar, sarma anında `events` artar |
| 05 | Aşağı sayma ve alt-taşma (`up = 0`) | İlk saat kenarında `0 -> arr` sarar, `0`'a doğru sayar, her sarmada `events` artar |
| 06 | Çalışma anında yön değişimi (`up: 1 -> 0`) | Sayım kaybı veya hatalı `events` artışı olmadan yön temiz şekilde tersine döner |
| 07 | Sayım ortasında duraklatma (`en = 0`) | Birden fazla saat çevrimi boyunca `count` ve `events` sabit kalır |
| 08 | Taşma sınırında duraklatma (`en = 0, count == arr`) | `en = 0` iken sarma gerçekleşmez ve `events` artmaz |
| 09 | Etkin iken senkron `clr` (`en = 1`) | `posedge clk` öncesi sıfırlanmaz; saat kenarında `count` `0` olur |
| 10 | Devre dışı iken senkron `clr` (`en = 0`) | `en = 0` olsa bile `posedge clk` anında `count` `0` olur |
| 12 | Etkin iken senkron `evc` (`en = 1`) | `count` saymaya devam ederken `posedge clk` anında `events` `0` olur |
| 13 | Devre dışı iken senkron `evc` (`en = 0`) | `count` duraklatılmış kalırken `posedge clk` anında `events` `0` olur |

### Öncelik ve Uç Durum Senaryoları (Tam Doğrulama)

| ID | Senaryo | Temel Kontrol |
| :---: | :--- | :--- |
| 11 | Taşma sınırında `clr` önceliği | `count == arr` iken `clr = 1`, `count`'ı `0` yapar ve `events` artışını **engeller** |
| 14 | Taşma sınırında `evc` önceliği | `count == arr` ve `events > 0` iken `evc = 1`, `count` `0`'a sararken `events`'i `0` yapar |
| 15 | Yukarı sayma modunda `arr = 0` (`up = 1`) | `count` `0` kalır, `events` her çevrimde `1` artar |
| 16 | Aşağı sayma modunda `arr = 0` (`up = 0`) | `count` `0` kalır, `events` her çevrimde `1` artar |

## 5. Yerel Doğrulama Komutları

[`CONTRIBUTING.md`](../../../CONTRIBUTING.md) dosyasındaki standart akışı izleyin:

```bash
verilator --lint-only -Wall timer_core.sv
iverilog -g2012 -o timer_core.vvp timer_core.sv tb_timer_core.sv
vvp timer_core.vvp