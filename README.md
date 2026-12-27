# PN16 · MATLAB’dan PYNQ-Z2’ye

**Amaç** • Her adımda bir bit üreten, tekrarlanabilir bir yalancı gürültü (PN) kaynağı kurmak ve tam periyottaki her kaydırma için otokorelasyonu denetlemek.

**Ölçülen sonuç** • MATLAB R2024a ve XSim 2025.1 aynı 65.535 biti üretti. MATLAB’da her sıfır dışı dairesel kaydırmada normalize otokorelasyon −1/65.535 çıktı. Vivado 2025.1, XC7Z020-1CLG400 için bit akışını üretti. Fiziksel kart deneyi henüz yapılmadı.

## 1. Önce dene

MATLAB’ın çalışma klasörünü bu README’nin bulunduğu klasör yap. Ek toolbox gerekmiyor.

```matlab
addpath('matlab')
b = pn16(32)                   % ilk 32 bit
run_pn16                       % testler, golden.txt ve grafik
open('matlab/pn16.m')          % tek başına çalışan üreteç
```

[Üreteç](matlab/pn16.m) yalnızca diziyi üretir. [Deney betiği](matlab/run_pn16.m) durumları, periyodu, dengeyi ve korelasyonu denetler. [Ölçüm çıktısı](results/matlab.txt) ile [grafik](results/autocorrelation.png) hazır.

![MATLAB’da tam periyot ve sonlu kayıt karşılaştırması](results/autocorrelation.png)

Kart hazırsa doğrudan [kart deneyine](#6-kart-deneyi) geçebilirsin. Kaynakları incelemek için yerel `gui/pn16.xpr` dosyasını aç. Taşınabilir paketi yeni bir klasöre çıkardıysan `project.cmd` aynı projeyi oluşturur.

## 2. Bir biti nasıl üretiyoruz?

Araştırma notunun §2.2, §7 ve §9 bölümlerindeki fikirleri kullandık. Genel amaçlı 32 bit simülasyon sayıları için önerilen xoshiro yerine burada ölçütü, **ikili PN dizisinin periyodik yan tepeleri** olarak belirledik. Maksimum uzunluklu ikili dizinin (m-sequence) iki seviyeli otokorelasyonu bu deney için doğrudan bir kabul ölçütü veriyor. [Golomb dizileri ders notları](https://www.cs.fsu.edu/~mascagni/DSoR/Slides/Golomb_Shift_Register_Sequences.pdf)

16 hücreli bir Fibonacci LFSR düşün. Durumu sayısal olarak soldan sağa q₁₅…q₀ yazıyoruz. Sağdaki q₀ o anki çıkış. Dört hücredeki 1 sayısı tekse geri besleme 1, çiftse 0 olur. Bu işlem GF(2) üzerinde toplam, yani XOR’dur. Her etkin saat kenarında bütün hücreler aynı anda güncellenir.

```text
    f = q₀ ⊕ q₂ ⊕ q₃ ⊕ q₅
    ↓
 [q₁₅] → [q₁₄] → … → [q₅] → [q₄] → [q₃] → [q₂] → [q₁] → [q₀] → b[n]
```

- Çıkış b[n] = q₀[n]. Kaydırmadan önce okunur.
- qᵢ[n+1] = qᵢ₊₁[n], i = 0,…,14. Yeni q₁₅[n+1] = f[n].
- qᵢ[n] = b[n+i] olduğundan **b[n+16] = b[n+5] ⊕ b[n+3] ⊕ b[n+2] ⊕ b[n]**.
- İleri kaydırma operatörüyle karakteristik polinom **p(x) = x¹⁶ + x⁵ + x³ + x² + 1**. Gecikme operatörüyle ters polinom x¹⁶ + x¹⁴ + x¹³ + x¹¹ + 1 olarak görünür. Tap listesini kullanırken çıkış ucu ve kaydırma yönü de belirtilmeli.

| Adım n | Eski durum (hex) | b[n] | f | Yeni durum |
|---:|---|---:|---:|---|
| 0 | ACE1 | 1 | 0 | 5670 |
| 1 | 5670 | 0 | 1 | AB38 |
| 2 | AB38 | 0 | 0 | 559C |
| 3 | 559C | 0 | 0 | 2ACE |
| 4 | 2ACE | 0 | 0 | 1567 |

Örneğin ACE1’in düşük baytı 11100001. q₀ ve q₅ bir, q₂ ve q₃ sıfır. İki tane 1’in XOR’u sıfır. Dolayısıyla sağa kaydırınca sola 0 girer. İlk 32 bit zaman sırasıyla **10000111001101010100010011100010**.

**Periyot nasıl kanıtlandı?** Sıfır durumunda geri besleme hep sıfır kalır. Diğer en fazla 2¹⁶−1 = 65.535 durum kullanılabilir. Betik, ardışık 16 çıkıştan o anki durumu yeniden kurar. Sıralandıklarında 1’den 65.535’e kadar her tamsayıyı tam bir kez verdiğini ve sonraki 16 bitin başlangıca döndüğünü doğrular. Böylece bu devrede maksimum periyot doğrudan gösterilmiş olur. Başka bir sıfır dışı seed aynı dizinin başka noktasından başlar. İki seed bağımsız iki kaynak sağlamaz.

## 3. Otokorelasyonun neden bu kadar küçük olduğu

0 → −1, 1 → +1 dönüşümünü x[n] = 2b[n]−1 ile yap. Böylece aynı bitler çarpıldığında +1, farklı bitler çarpıldığında −1 gelir. Ham 0/1 çarpımı, 0 ile 0’ın eşleşmesini saymadığından aynı sonucu vermez. Burada ortalama çıkartılmıyor.

$$
R[k] = \frac{1}{N} \sum_{n=0}^{N-1} x[n]x[(n+k)\bmod N]
     = \frac{N-2D[k]}{N}
$$

D[k], bir periyotta farklı çıkan bit çiftlerinin sayısıdır. k=0 için D=0 ve R=1 olur. k=N’de tepe geri gelir.

**Neden her 1 ≤ k < N için D[k] = 32.768?** Orijinal ve kaydırılmış dizinin XOR’u da aynı doğrusal bağıntıya uyar. İki faz farklı olduğundan bu XOR dizisi tamamen sıfır olamaz. Tek bir maksimum uzunluklu döngü bulunduğu için XOR dizisi de o döngünün bir fazıdır. Olası 16 bitlik durumların 32.768 tanesinde q₀=1’dir. Dışarıda kalan tek durum sıfır olduğundan bu sayı değişmez. Böylece 32.767 eşleşme ve 32.768 farklılık elde edilir.

$$
R[k] = \frac{32767-32768}{65535} = -\frac{1}{65535}
\approx -0.000015259022
$$

N tek olduğu için N adet ±1’in toplamı sıfır olamaz. Dolayısıyla bu uzunluktaki ikili bir dizide her yan tepede mümkün olan en küçük mutlak değere ulaşıyoruz.

### Dairesel ve doğrusal ölçümü ayır

```matlab
b = pn16();
x = 2*double(b)-1;
N = numel(x);
R = real(ifft(abs(fft(x)).^2))/N;
R(1)                         % k = 0
max(abs(R(2:end)))           % bütün dairesel yan tepeler
k = 17;
sum(x.*circshift(x,-k))/N    % tek gecikmeyi doğrudan kontrol et
```

FFT gücü ters dönüştürüldüğünde dairesel çarpım toplamları elde edilir. Uzunluğu tam N bırakmak başa sarmayı sağlar. Sıfır dolgusu ile 2N−1 uzunluğa çıkınca uçlar üst üste binmez. Bu ikinci ölçümde yalnız N−k çarpım toplanır, burada yine N’ye bölüyoruz. ACE1 başlangıcı için en büyük mutlak aperiyodik yan tepe **0,004684520**, k=11.364. Kısa bir kayıtta veya farklı normalizasyonda başka değerler beklenir. Grafiğin son bölümünde dikey eksen okunabilsin diye her iki sonuç 1.000 ile çarpıldı.

### Neden her saatte 16 bitlik yazmacı sayı olarak almıyoruz?

Ardışık iki durum 15 bit paylaşır. Deneyde durum tamsayılarının dairesel Pearson korelasyonu k=1’de **0,499977** çıktı. Her 16 adımda bir sayı alırsan ilk gecikme **−0,00004578** olur, ancak k=4.096’da tekrar **0,499977** görülür. Çünkü 16 × 4.096 = 65.536 ≡ 1 (mod 65.535). Sadece ilk gecikmeye bakmak bu ilişkiyi gizler. Düşük yan tepe garantisi seri PN çıkışına aittir. Dizi deterministiktir, gizli anahtar veya bağımsız Monte Carlo örnekleri için uygun değildir.

## 4. MATLAB modelinden VHDL devresine

| Kavram | MATLAB | VHDL |
|---|---|---|
| Eski durum | q(1) düşük anlamlı bit | q(0) düşük anlamlı bit |
| Geri besleme | 1, 3, 4, 6 numaralı konumlar | 0, 2, 3, 5 numaralı bitler |
| Kaydırma | `[q(2:16), f]` | `feedback & q(15 downto 1)` |
| Zaman | Bir döngü adımı | en_i=1 olan yükselen kenar |
| Başlangıç | ACE1 | Senkron rst_i=1, enable’dan öncelikli |

[Çekirdek](rtl/pn16.vhd) 16 flip-flop ile bir XOR ağı tarif eder. Kaydırma sabit bağlantılardan oluşur. en_i=0 iken durum tutulur. chip_o geçerli durumu sürekli gösterir. İlk bitin iki kez sayılmaması için alıcı, reset kalktıktan sonra yalnız etkin kenarlarda örnek alır. first_o başlangıç durumunu işaretler, bekleme boyunca 1 kalabilir.

[Otokorelasyon denetleyicisi](rtl/acf_scan.vhd) iki kopyayı aynı seed ile başlatır. A ve B önce aynı fazdadır. Her kaydırmada 65.535 saat boyunca A XOR B bir olan örnekleri sayar. Sonraki tek saatte sonucu kontrol eder, A’yı tutar ve B’yi bir adım ilerletir. 16 bit sayaç 65.535’ten sıfıra döner. Böylece bir sonraki ölçümde k bir artar. Örnekleri RAM’e yazmak gerekmez.

| k | Beklenen D | Beklenen R |
|---:|---:|---:|
| 0 | 0 | 1 |
| 1…65.534 | 32.768 | −1/65.535 |

Her karşılaştırmada tam sayı kullanılır. Bir tek hatalı sonuç bile LED3’ü reset gelene kadar açık tutar. Tam tarama **65.535 × 65.536 / 125.000.000 = 34,35921408 saniye** sürer. Bu süre saat frekansından hesaplandı.

[Kart modülü](rtl/pynq_top.vhd) aynı çekirdeğin üçüncü bir kopyasını ölçüm çıkışı için kullanır. 125 MHz tek saat alanıdır. 125 çevrimde bir gelen enable, Pmod’a saniyede 1.000.000 bit verir. Ölçüm çıkışı tarama bitince de devam eder. BTN0 ve SW0 için iki kademeli senkronizasyon kullanılır. Senkronizasyon mekanik kontak sıçramasını filtrelemez. Anahtarı ayarladıktan sonra BTN0’a basıp bırak.

## 5. Yeniden üretim ve doğrulama

- MATLAB’da `run_pn16` ile [referans veriyi](results/golden.txt) üret. Paket bu veriyi içerir.
- Windows’ta proje kökünde `.\sim.cmd` ile XSim testini çalıştır. [Testbench](tb/tb_pn16.vhd) ilk uyumsuz bitin sıfır tabanlı indeksini bildirir. Başarı durumunda [üç PASS satırı](results/simulation.txt) oluşur.
- MATLAB’da `check_capture('build/sim/pmod_sim.csv')` ile simüle edilmiş pin kaydını geri oku.
- `.\build.cmd` ile sentez, yerleştirme, yönlendirme ve bitstream üretimini tekrarla. [Tcl akışı](build.tcl) süre denetimi başarısız olursa yeni bitstream yazmaz. Başarı göstergesi `PN16_BUILD_PASS`.
- `.\project.cmd` ile Vivado GUI projesini hazırla. `gui/pn16.xpr` içinde **Run Simulation → Run Behavioral Simulation** seç. Dalga biçiminde ilk 300 ns’ye yakınlaşarak clk, rst, en ve chip sinyallerini incele. `dut/q` sinyalini eklediğinde simülasyonu başa alıp yeniden çalıştır. GUI ile bitstream üretmek için **Generate Bitstream** seç. GUI çıktı yolu `gui/pn16.runs/impl_1/pynq_top.bit`.
- Farklı bir kurulumda PowerShell’den örneğin `$env:VIVADO_BIN='C:\Vivado\2025.1\Vivado\bin'` yolunu güncelle. Proje VHDL-2008 kullanıyor. Zynq-7000 cihaz desteği gerekli.

| Kontrol | Sonuç |
|---|---|
| MATLAB tam periyot | 65.535 farklı durum, 32.768 bir, 32.767 sıfır |
| MATLAB tüm dairesel yan tepeler | Teoriden azami mutlak sapma 1,64 × 10⁻¹⁷ |
| XSim çekirdek ve Pmod | Tam periyot birebir eşleşme, enable bekletme ve sonraki SYNC doğru |
| XSim donanım sayacı | k=0,1,2,3 için normal çalışma ve kasıtlı hata testi geçti |
| [Kaynaklar](results/hierarchy.rpt) | Kart modülü toplam 44 LUT, 138 FF, 0 BRAM, 0 DSP |
| [Zamanlama](results/timing.rpt) | 8 ns saat, WNS +3,302 ns, WHS +0,090 ns, kısıtsız iç uç yok |
| [Yönlendirme](results/route.rpt) | 196/196 hat tamamlandı, hata yok |

Tam 65.535 kaydırmanın matematiksel kontrolü MATLAB’da yapıldı. XSim’de zamandan kazanmak için sadece denetleyicinin son kaydırması 3 olarak ayarlandı. Üretilen bitstream’de bu değer 65.534. Kart üzerindeki bütün tarama ve gerçek pinlerin yakalanması fiziksel deneye kalıyor.

[DRC raporundaki](results/drc.rpt) ZPS7-1 uyarısı PS7 işlemci bloğunun bulunmadığını bildiriyor. Bu deney programlanabilir mantıkta (PL) çalışır. ARM, DDR, Linux veya PYNQ overlay başlatmaz. [XDC](pynq_z2.xdc) asenkron insan girişleri ile LED ve prob çıkışlarını haricî senkron zamanlama analizinden hariç tutar. 125 MHz sonucu iç yollar için geçerlidir. Farklı bir devreye yüksek hızda veri aktarılacaksa alıcının zamanlama şartlarına göre yeni I/O kısıtları gerekir.

## 6. Kart deneyi

[TUL PYNQ-Z2 kılavuzu, bölümler 4, 5, 14 ve 16](https://dpoauwgwqsy2x.cloudfront.net/Download/pynqz2_user_manual_v1_0.pdf) kartın açılış ayarlarını ve pin eşleşmelerini verir.

1. Güç kapalıyken Pmod B’ye bağlı diğer sürücüleri ayır. JP1’i JTAG konumuna al. Kartı uygun güç kaynağıyla besle. PROG/UART micro-USB portunu veri destekli kabloyla bilgisayara bağla. SW0 aşağıda olsun.
2. Gücü aç. Vivado’da **Open Hardware Manager → Open Target → Auto Connect** yolunu izle. XC7Z020 üzerinde **Program Device** ile [results/pn16.bit](results/pn16.bit) dosyasını yükle. Bu işlem geçici PL yapılandırmasıdır. Flash’a yazma gerekmez.
3. BTN0’a basıp bırak. LED0 yanıp söner, LED1 tarama boyunca yanar. Yaklaşık 34,36 saniye sonra LED1 söner, LED2 yanar. LED3 kapalı kalmalı.
4. SW0’ı yukarı alıp BTN0’a tekrar basıp bırak. Her kaydırmanın ilk karşılaştırması ters çevrilir. İlk kontrol yaklaşık 0,524 ms sonra LED3’ü yakmalı. Tarama devam eder, LED2 yanmaz. Pmod verisi bu hata enjeksiyonundan etkilenmez.
5. SW0’ı aşağı indirip BTN0 ile testi sıfırla. LED2’nin tekrar yandığını doğrula.

| İşaret | FPGA pini | Görevi |
|---|---|---|
| CLK | H16 | Ethernet PHY’den gelen 125 MHz |
| BTN0 / SW0 | D19 / M20 | Yeniden başlatma / hata enjeksiyonu |
| LED0 / LED1 | R14 / P14 | Saat etkinliği / tarama sürüyor |
| LED2 / LED3 | N16 / M14 | Bütün kontroller geçti / hata yakalandı |
| Pmod B pin 1 | W14 | PN verisi |
| Pmod B pin 2 | Y14 | Yükselen kenarda örnekleme, 1 MHz |
| Pmod B pin 3 | T11 | Her periyodun ilk bitinde SYNC=1 |
| Pmod B pin 5 | GND | Ortak toprak |

**LED0 hiç yanmıyorsa** önce DONE göstergesini ve BTN0’ın bırakıldığını kontrol et. H16 saati Ethernet PHY’den gelir. PHY reset altında tutulursa bu saat durur. Kartın PROG düğmesi PL yapılandırmasını siler. Deneyi başlatmak için BTN0 kullan.

**İsteğe bağlı ölçüm** • 3,3 V uyumlu lojik analizörün girişlerini güç kapalıyken bağla. Ortak toprağı unutma. İki SYNC darbesini görecek kadar uzun, örneğin 150 ms kayıt al. Pmod B pin 2’nin her yükselen kenarı başına bir satır üret. Veriyi başlıksız, zaman sütunu olmadan `PN,SYNC` sırasıyla iki sütun halinde kaydet. Ham zaman örneklerini doğrudan vermek aynı biti birden çok kez saydırır.

```matlab
addpath('matlab')
check_capture('kart.csv')
```

[Kontrol işlevi](matlab/check_capture.m) ilk SYNC işaretinden başlar. Bir sonraki SYNC tam 65.535 bit sonra olmalı. Bitler tutmazsa ilk farkı bildirir. Bitler tutarsa tam periyodu kullanıp yan tepeleri yeniden ölçer. Dahili sayaç ile pin kaydı farklı parçaları sınar. İç testin geçmesi Pmod bağlantısının doğru olduğunu tek başına göstermez.

## 7. İki haftalık notu bu deneye uyarlama

| Gün | Çalışma | Gösterilecek kanıt |
|---|---|---|
| 1–3 | XOR ve seed, ilk beş adımı elle çıkarma | Durum tablosu ve MATLAB ile ilk 32 bit |
| 4–5 | Tam periyot ve denge | Durum sayısı ve 1/0 adetleri |
| 6–7 | Dairesel ve aperiyodik ölçüm, tamsayı karşı örneği | Grafik, k=1 ve k=4096 karşılaştırması |
| 8–9 | VHDL, enable, reset ve referans karşılaştırması | XSim PASS satırları ve dalga biçimi |
| 10–11 | Sentez, zamanlama ve kart deneyi | Kaynak tablosu, LED2 ve hata testi |
| 12–14 | Varsa pin kaydı, sonuçlar ve rapor | Donanım kaydını simülasyondan ayrı etiketle |

**Üretken yapay zekâ beyanı** • MATLAB ve VHDL kodları, testler ve açıklamalar OpenAI Codex yardımıyla hazırlandı. Buradaki sayısal sonuçlar MATLAB, XSim ve Vivado koşumlarından gelir. Fiziksel kart sonucu olarak sunulmamalıdır.
