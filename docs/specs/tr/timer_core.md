# `timer_core` Tasarım Spesifikasyonu ve Doğrulama Planı

> **Dil / Language:** Türkçe | [English](../en/timer_core.md)

## 1. Genel Bakış

`timer_core`; otomatik yeniden yükleme sınırına (`arr`), asenkron aktif-düşük reset'e (`rst_n`), senkron sayaç temizlemeye (`clr`) ve senkron temizlemeli (`evc`) bağımsız bir taşma/alt-taşma olay sayacına (`events`) sahip, veri yolundan bağımsız 32-bit çift yönlü bir donanım zamanlayıcısıdır.

## 2. Port Arayüzü

| Sinyal | Yön | Genişlik | Açıklama |
| :--- | :---: | :---: | :--- |
| `clk` | `input` | 1 | Sistem saat sinyali (yükselen kenar tetiklemeli) |
| `rst_n` | `input` | 1 | Asenkron aktif-düşük reset (`count <= 0`, `events <= 0`) |
| `en` | `input` | 1 | Zamanlayıcı etkinleştirme (`1`: sayma aktif, `0`: mevcut durumu koru) |
| `up` | `input` | 1 | Sayma yönü (`1`: yukarı sayma, `0`: aşağı sayma) |
| `clr` | `input` | 1 | `count` için senkron temizleme (`count <= 0`, o çevrimde `events` artışını engeller) |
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
4. **Diğer durumlarda:** `events` değerini korur.

### Uç Durum Politikaları
* **Reset sonrası aşağı sayma:** `count` reset sonrası `0` olduğundan, aşağı saymayı etkinleştirmek (`up == 0`, `en == 1`) ilk yükselen saat kenarında `0 -> arr` sarımı yapar ve `events` değerini `1` yapar.
* **`arr == 0`:** Etkin olan her saat çevrimi bir sarma tetikler (her iki yönde de `count` `0` kalır ve `events` her çevrimde `1` artar).

## 4. Doğrulama Planı (vPlan)

Kendi kendini doğrulayan testbench (`tb_timer_core.sv`), tüm senaryolar geçtiğinde `PASS` yazdırmalı ve herhangi bir uyuşmazlıkta `$fatal(1, ...)` ile sonlanmalıdır.

### Temel Senaryolar (PR Merge İçin Zorunlu)

| ID | Senaryo | Uyaran ve Beklenen Davranış |
| :---: | :--- | :--- |
| 01 | Devre dışı iken asenkron reset (`rst_n = 0`, `en = 0`) | Sıfırdan farklı `count` ve `events` değerlerine ulaşıp `en = 0` yapın, saat kenarı olmadan `rst_n = 0` uygulayın; `count == 0` ve `events == 0` anında doğrulanır |
| 02 | Etkin iken asenkron reset (`rst_n = 0`, `en = 1`) | `en = 1` ile sıfırdan farklı `count` ve `events` değerlerine ulaşın, saat kenarı olmadan `rst_n = 0` uygulayın; `count == 0` ve `events == 0` anında doğrulanır |
| 03 | Saat kenarları boyunca aktif tutulan asenkron reset (`rst_n = 0`, `en = 1`) | `en = 1` iken birden fazla yükselen saat kenarı boyunca `rst_n = 0` tutun; `count == 0` ve `events == 0` sabit kalır |
| 04 | Yukarı sayma ve `0`'a taşma (`up = 1`) | Reset'ten sonra `en = 1, up = 1` ile `arr + 1` çevrim ilerleyin; `count`'ın `0 -> arr -> 0` sardığı ve `events == 1` olduğu doğrulanır |
| 05 | Aşağı sayma ve `arr`'ye alt-taşma (`up = 0`) | Reset'ten sonra `en = 1, up = 0` ile `arr + 2` çevrim ilerleyin; ilk çevrimde `0 -> arr`, ardından `0`'a iniş, ikinci `arr` sarımı ve `events == 2` doğrulanır |
| 06 | Çalışma anında yön değişimi (`up: 1 -> 0`) | Ara bir değere kadar (`0 < count < arr`) yukarı sayın, `up = 0` yapıp 1 çevrim ilerleyin; `count`'ın `1` azaldığı ve `events == 0` kaldığı doğrulanır |
| 07 | Sayım ortasında duraklatma (`en = 0`) | Ara bir değere (`0 < count < arr`) ilerleyin, `en = 0` yapıp birden fazla çevrim bekleyin; `count` ve `events` sabit kalır |
| 08 | Taşma sınırında duraklatma (`en = 0`, `count == arr`) | `count == arr` değerine ulaşın, `en = 0` yapıp birden fazla çevrim bekleyin; `count == arr` korunur (taşma olmaz) ve `events` artmaz |
| 09 | Etkin iken senkron sayaç temizleme (`clr = 1`, `en = 1`) | Sıfırdan farklı bir `count` değerinde `en = 1` ile `clr = 1` uygulayın; `posedge clk` öncesi `count`'ın korunduğu, yükselen kenarda `0` olduğu (`events` değişmeden) doğrulanır |
| 10 | Devre dışı iken senkron sayaç temizleme (`clr = 1`, `en = 0`) | Sıfırdan farklı bir `count` değerinde `en = 0` ve `clr = 1` uygulayın; `posedge clk` öncesi `count`'ın korunduğu, yükselen kenarda `0` olduğu doğrulanır |
| 12 | Etkin iken senkron olay temizleme (`evc = 1`, `en = 1`) | `events > 0` durumuna ulaşın, `en = 1` ile `evc = 1` uygulayın; `posedge clk` öncesi `events`'in korunduğu, yükselen kenarda `count` saymaya devam ederken `events == 0` olduğu doğrulanır |
| 13 | Devre dışı iken senkron olay temizleme (`evc = 1`, `en = 0`) | `events > 0` durumuna ulaşın, `en = 0` ve `evc = 1` uygulayın; `posedge clk` öncesi `events`'in korunduğu, yükselen kenarda `count` sabit kalırken `events == 0` olduğu doğrulanır |

### Öncelik ve Uç Durum Senaryoları (Tam Doğrulama)

| ID | Senaryo | Uyaran ve Beklenen Davranış |
| :---: | :--- | :--- |
| 11 | Taşma sınırında senkron `clr` önceliği (`clr = 1`, `count == arr`) | `en = 1` ile `count == arr` değerine ulaşıp `clr = 1` uygulayın; `posedge clk` öncesi `count`'ın korunduğu, yükselen kenarda `0` olup `events` artışını **engellediği** doğrulanır |
| 14 | Taşma sınırında senkron `evc` önceliği (`evc = 1`, `count == arr`) | `en = 1` ile `events > 0` ve `count == arr` durumuna ulaşıp `evc = 1` uygulayın; `posedge clk` öncesi `events`'in korunduğu, yükselen kenarda `count` `0`'a sararken `events`'in artışı ezip `0` olduğu doğrulanır |
| 15 | Yukarı sayma modunda `arr = 0` uç durumu (`up = 1`) | `arr = 0, en = 1, up = 1` ile `N` çevrim ilerleyin; `count == 0` ve `events == N` doğrulanır |
| 16 | Aşağı sayma modunda `arr = 0` uç durumu (`up = 0`) | `arr = 0, en = 1, up = 0` ile `N` çevrim ilerleyin; `count == 0` ve `events == N` doğrulanır |

## 5. Yerel Doğrulama Komutları

[`CONTRIBUTING.md`](../../../CONTRIBUTING.md) dosyasındaki standart akışı takip edin:

```bash
verilator --lint-only -Wall timer_core.sv
iverilog -g2012 -o timer_core.vvp timer_core.sv tb_timer_core.sv
vvp timer_core.vvp
```