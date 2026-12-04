# EE2003 Digital Design Project — Parking Sensor (Basys 3 FPGA)

## Kurulum ve Çalıştırma (AMD Vivado)

Bu repo, Vivado'nun ürettiği geçici derleme dosyalarını içermez. Projeyi bilgisayarınızda tek komutla oluşturup açmak için `build.tcl` betiğini kullanabilirsiniz.

### Gereksinimler
* AMD Vivado (2025.2 veya uyumlu bir sürüm)

### Proje Klasör Yapısı
```text
.
├── src/                # VHDL / Verilog tasarım dosyaları
├── sim/                # Testbench dosyaları
├── constraints/        # Pin atama dosyaları (.xdc)
├── build.tcl           # Vivado projesini otomatik oluşturan TCL betiği
└── README.md
```

---

### Linux İçin Çalıştırma

Repoyu klonladıktan sonra **Terminal (Bash)** üzerinden proje klasörüne girin:

```bash
git clone <repo-linki>
cd <proje-klasoru>
```

* **Arayüz (GUI) ile açmak için:**
  ```bash
  vivado -source build.tcl
  ```
* **Arayüz açmadan bitstream üretmek için (Batch Modu):**
  ```bash
  vivado -mode batch -source build.tcl
  ```

> **Not:** `vivado` komutu `PATH` değişkenine ekli değilse, önce ortam değişkenlerini yükleyin veya tam yol ile çalıştırın:
> ```bash
> /path/to/Vivado/2025.2/bin/vivado -source build.tcl
> ```

---

### Windows İçin Çalıştırma

Repoyu klonladıktan sonra **Command Prompt (CMD)**, **PowerShell** veya **Vivado 2025.2 Tcl Shell** üzerinden proje klasörüne girin:

```powershell
git clone <repo-linki>
cd <proje-klasoru>
```

* **Arayüz (GUI) ile açmak için:**
  ```powershell
  vivado -source build.tcl
  ```
* **Arayüz açmadan bitstream üretmek için (Batch Modu):**
  ```powershell
  vivado -mode batch -source build.tcl
  ```

> **Not:** `vivado` komutu doğrudan tanınmazsa, Başlat menüsünden **Vivado 2025.2 Tcl Shell**'i açıp yukarıdaki komutları çalıştırabilir veya tam yol kullanabilirsiniz:
> ```cmd
> C:\Xilinx\Vivado\2025.2\bin\vivado.bat -source build.tcl
> ```

---

### Geliştiriciler İçin: `build.tcl` Dosyasını Güncelleme
Projeye yeni kaynak dosya veya constraint eklediğinizde, Vivado arayüzünün en altındaki **Tcl Console** sekmesinden şu komutu çalıştırarak kurulum betiğini güncelleyin:

```tcl
write_project_tcl -force ./build.tcl
```

Basys 3 FPGA kartı ve HC-SR04 ultrasonik mesafe sensörü kullanılarak VHDL ile geliştirilen park sensörü projesinin ortak tasarım standartları, modül arayüzleri ve dosya yapısıdır.

## 1. Proje Dosya Yapısı

* **Design Sources:** `parking_sensor.vhd` (Top-Level), `sync_2ff.vhd`, `edge_detector.vhd`, `clock_divider.vhd`, `hc_sr04_ctrl.vhd`, `distance_reg.vhd`, `led_buzzer_ctrl.vhd`, `rounding_bcd.vhd`, `seven_seg_ctrl.vhd`, `lcd_ctrl.vhd`
* **Simulation Sources:** `tb_parking_sensor.vhd`
* **Constraints:** `basys3_constraints.xdc`

## 2. Genel Sistem Standartları

* **Saat Sinyali (`clk`):** `100 MHz`, tüm senkron işlemler `rising_edge(clk)` ile tetiklenir.
* **Reset Mantığı (`rst`):** **Active-High** (`rst = '1'` iken sıfırlama yapılır).
* **Simülasyon Generiği (`SIM_MODE`):** `boolean := false` (Gerçek donanımda `false`, testbench içinde `true`).
* **Çıkış Polariteleri:**
  * `led_g`, `led_y`, `led_r`, `buzzer`, `trig`: **Active-High** (`'1'` aktif).
  * `seg`, `an` (Basys 3 dahili 7-segment): **Active-Low** (`'0'` aktif).

## 3. Ortak Sinyaller, Veri Tipleri ve Kullanıldığı Dosyalar

| Sinyal / Port Grubu | Zorunlu Veri Tipi | Açıklama | Kullanıldığı Dosyalar |
| :--- | :--- | :--- | :--- |
| **`clk`, `rst`** | `STD_LOGIC` | 100 MHz sistem saati ve active-high reset | `parking_sensor.vhd`, `sync_2ff.vhd`, `edge_detector.vhd`, `clock_divider.vhd`, `hc_sr04_ctrl.vhd`, `distance_reg.vhd`, `seven_seg_ctrl.vhd`, `lcd_ctrl.vhd`, `tb_parking_sensor.vhd` |
| **Mesafe Verisi** (`distance_raw`, `distance_cm`, `d_in`, `d_out`) | `STD_LOGIC_VECTOR(8 downto 0)` | 9-bit binary mesafe (0–511 cm), `unsigned` olarak işlenir | `parking_sensor.vhd`, `hc_sr04_ctrl.vhd`, `distance_reg.vhd`, `led_buzzer_ctrl.vhd`, `rounding_bcd.vhd` |
| **BCD Haneleri** (`hundreds`, `tens`, `ones`) | `STD_LOGIC_VECTOR(3 downto 0)` | 4-bit BCD basamakları (0–9) | `parking_sensor.vhd`, `rounding_bcd.vhd`, `seven_seg_ctrl.vhd`, `lcd_ctrl.vhd` |
| **`tick_1us`** | `STD_LOGIC` | 1 MHz (1 µs) tek clock'luk darbe | `parking_sensor.vhd`, `clock_divider.vhd`, `hc_sr04_ctrl.vhd` |
| **`tick_1khz`** | `STD_LOGIC` | 1 kHz (1 ms) tek clock'luk darbe | `parking_sensor.vhd`, `clock_divider.vhd`, `seven_seg_ctrl.vhd`, `lcd_ctrl.vhd` |
| **`blink_clk`, `buz_low_clk`, `buz_high_clk`** | `STD_LOGIC` | LED yanıp sönme (2 Hz) ve buzzer ton saatleri (500 Hz / 2 kHz) | `parking_sensor.vhd`, `clock_divider.vhd`, `led_buzzer_ctrl.vhd` |
| **`echo`, `echo_sync`, `echo_rise`, `echo_fall`** | `STD_LOGIC` | Sensör echo hattı, senkronize hali ve kenar darbeleri | `parking_sensor.vhd`, `sync_2ff.vhd`, `edge_detector.vhd`, `hc_sr04_ctrl.vhd`, `basys3_constraints.xdc` |
| **`load_reg` / `load_en`** | `STD_LOGIC` | Ölçüm tamamlandığında register'ı güncelleyen 1 clock'luk sinyal | `parking_sensor.vhd`, `hc_sr04_ctrl.vhd`, `distance_reg.vhd` |
| **`trig`, `led_g`, `led_y`, `led_r`, `buzzer`** | `STD_LOGIC` | Dış donanım kontrol çıkışları | `parking_sensor.vhd`, `hc_sr04_ctrl.vhd` (`trig`), `led_buzzer_ctrl.vhd`, `basys3_constraints.xdc` |
| **`seg`, `an`** | `STD_LOGIC_VECTOR(6 downto 0)` / `(3 downto 0)` | 7-segment (`g f e d c b a` sırası) ve anot seçimi | `parking_sensor.vhd`, `seven_seg_ctrl.vhd`, `basys3_constraints.xdc` |
| **`lcd_rs`, `lcd_en`, `lcd_data`** | `STD_LOGIC` / `STD_LOGIC_VECTOR(7 downto 0)` | 16x2 LCD 8-bit kontrol ve ASCII veri yolu | `parking_sensor.vhd`, `lcd_ctrl.vhd`, `basys3_constraints.xdc` |
| **`SIM_MODE`** (Generic) | `boolean := false` | Simülasyon hızlandırma parametresi | `parking_sensor.vhd`, `clock_divider.vhd`, `hc_sr04_ctrl.vhd`, `tb_parking_sensor.vhd` |

## 4. Kütüphane ve İsimlendirme Kuralları

* **`IEEE.STD_LOGIC_1164.ALL`:** Tüm `.vhd` dosyalarında bulunur.
* **`IEEE.NUMERIC_STD.ALL`:** Aritmetik ve karşılaştırma yapan `clock_divider.vhd`, `hc_sr04_ctrl.vhd`, `led_buzzer_ctrl.vhd`, `rounding_bcd.vhd`, `seven_seg_ctrl.vhd` ve `lcd_ctrl.vhd` dosyalarında bulunur.
* `STD_LOGIC_ARITH` veya `STD_LOGIC_UNSIGNED` kütüphaneleri çakışma yaratmaması için **eklenmemelidir**.
* **Dosya ve `entity` Adı:** `parking_sensor.vhd` içinde `entity work.<modul_adi>` ile çağrıldıkları için dosya adı ile `entity` adı birebir aynı olmalıdır (`sync_2ff`, `edge_detector`, `clock_divider`, `hc_sr04_ctrl`, `distance_reg`, `led_buzzer_ctrl`, `rounding_bcd`, `seven_seg_ctrl`, `lcd_ctrl`, `parking_sensor`).

## 5. Donanım Güvenlik Notu

HC-SR04 sensörü **5 V**, Basys 3 pinleri ise **3.3 V** lojik seviyesinde çalıştığı için `echo` hattına mutlaka gerilim bölücü (örneğin $R_1 = 1\,\text{k}\Omega$, $R_2 = 1.8\,\text{k}\Omega \rightarrow \approx 3.21\,\text{V}$) bağlanmalıdır.


