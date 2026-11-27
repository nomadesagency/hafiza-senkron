# 🧠 Hafıza Senkron: Claude Code hafızası her bilgisayarda aynı olsun

Bu bir kurulum talimatıdır. Claude, aşağıdaki adımları sırayla uygula. Bir adımda "dur" dediğim yerde dur ve bana sor, tahmin yürütme.

## Ne kuruluyor?
Claude Code bu projede öğrendiklerini (hafıza dosyalarını) `~/.claude/projects/<proje-anahtarı>/memory/` altına yazar. Bu klasör yalnız bu bilgisayarda durur, diğer bilgisayarlarım onu görmez.

Kurulumdan sonra hafıza, projenin içindeki `memory/` klasöründe yaşayacak. Eski konum o klasöre bir kısayol (symlink) olacak. Sen her zamanki yere yazmaya devam edeceksin, dosyalar bulut klasörüne düşecek. Proje Google Drive, Dropbox, iCloud Drive ya da OneDrive içinde olduğu için tüm bilgisayarlarım aynı hafızayı paylaşacak.

Bir de açılış kontrolü (SessionStart hook'u) kurulacak. Proje başka bir bilgisayarda açıldığında bağı kendisi kurar, bozulursa onarır, her şey yolundaysa hiçbir şey söylemez.

## Adım 1 · Ortamı kontrol et
- **Claude Code (terminal, VS Code eklentisi, masaüstü uygulamasının Code sekmesi):** devam et.
- **Masaüstü uygulamasının Chat sekmesi:** komut çalıştıramaz. Dur ve bana şunu söyle: "Bu kurulum Chat sekmesinde çalışmaz, promptu Code sekmesinde veya VS Code'da tekrar ver."
- **Windows (WSL dışı):** dur ve bana "Windows şimdilik desteklenmiyor" de. macOS ve Linux desteklenir.
- `python3 --version` çalıştır. macOS'ta Command Line Tools kurulum penceresi açılırsa ya da komut yoksa dur ve bana `xcode-select --install` önerisini yap. Onaysız kurma.

## Adım 2 · Projenin bulut klasöründe olduğunu doğrula
Proje kökü, bu oturumun çalışma klasörüdür. Yolu bana göster ve bulut klasöründe mi bak:
- macOS: `~/Library/CloudStorage/` (Google Drive, Dropbox, OneDrive), `~/Library/Mobile Documents/com~apple~CloudDocs/` (iCloud Drive)
- Linux veya eski kurulumlar: yolda `Dropbox`, `Google Drive`, `OneDrive` geçmesi

Bulut klasöründe değilse dur ve bana sor. Bu kurulum projenin senkron bir klasörde olmasına dayanır.

Proje bir git deposunun alt klasörüyse bana söyle: Claude Code hafızayı deponun köküne bağlar, `memory/` klasörü de deponun kökünde açılır.

## Adım 3 · Script'leri indir ve oku
```bash
mkdir -p .claude/memory-sync
for f in link.sh guard.sh encode.py; do
  curl -fsSL "https://raw.githubusercontent.com/nomadesagency/hafiza-senkron/main/memory-sync/$f" -o ".claude/memory-sync/$f"
done
```
Bu talimatı `hafiza-senkron` plugin'i üzerinden açtıysan indirme yapma: plugin kökündeki `memory-sync/` klasöründen aynı üç dosyayı `.claude/memory-sync/` klasörüne kopyala.

Üç dosyayı da oku ve bana tek cümleyle ne yaptıklarını söyle. Beklenmedik bir şey görürsen (dosya silme, ağ isteği, proje dışına yazma) dur.

## Adım 4 · Yolları karşılaştır
```bash
bash .claude/memory-sync/link.sh --print
```
Çıktıdaki `Local path` satırını, sistem talimatında yazan kendi hafıza klasörünle karşılaştır (sondaki `/` önemsiz). Aynı değilse **dur**: iki yolu bana göster, devam etme. Bu, Claude Code'un klasör adlandırması değişti demektir ve script yanlış yere bağlar.

## Adım 5 · Bağla
```bash
bash .claude/memory-sync/link.sh
```
- `moved N memory file(s)`: bu ilk bilgisayar, hafıza bulut klasörüne taşındı. Güvenlik kopyası eski yerin yanında durur.
- `This machine had its own memory files`: bulut klasöründe zaten hafıza varmış (başka bilgisayar önce kurmuş). Bu bilgisayarın hafızası `memory/_machine-backup-...` klasörüne kopyalandı. Yedekte olup ana hafızada olmayan bilgileri ana hafızaya ekle, gerçek bir çelişki varsa bana sor, sonra yedek klasörünü sil.
- `ERROR`: çıktıyı bana göster.

## Adım 6 · Açılış kontrolünü ekle
`.claude/settings.json` dosyasına (projenin, `settings.local.json` değil: diğer bilgisayarlara bu dosya gider) şu hook'u ekle:

```json
{
  "hooks": {
    "SessionStart": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "bash \"$CLAUDE_PROJECT_DIR/.claude/memory-sync/guard.sh\" 2>&1 || true",
            "timeout": 15
          }
        ]
      }
    ]
  }
}
```
Dosya varsa mevcut ayarlara ve hook'lara dokunma, bunu `SessionStart` listesine ekle. Ekledikten sonra dosyanın geçerli JSON olduğunu kontrol et (`python3 -m json.tool .claude/settings.json`).

Sonra kontrolü elle çalıştır: `bash .claude/memory-sync/guard.sh`. Çıktı boşsa her şey yolunda.

## Adım 7 · Bulut ayarı
- **iCloud Drive / OneDrive:** proje klasörü için "Bu cihazda tut" / "Always keep on this device" seçeneğini açmamı söyle. Yer açmak için dosyalar buluta itilirse hafıza okunamayabilir.
- **Google Drive / Dropbox:** ek ayar gerekmez.

## Adım 8 · Bana haber ver
> ✅ Hafıza Senkron kuruldu. Proje: [yol] · Hafıza: [proje]/memory ([N] dosya) · Açılış kontrolü: .claude/settings.json.
> Diğer bilgisayarlarında: bulut senkronu bitince projeyi Claude Code'da aç. Bağ kendiliğinden kurulur. O bilgisayarda eski hafıza varsa yedeklenir ve sana birleştirmeyi önerir.

## Kullanım notları (bana göster)
- Projeyi her bilgisayarda kök klasöründen aç. Alt klasörden açılırsa hafıza başka bir anahtara yazılabilir.
- Aynı hafıza dosyası iki bilgisayarda aynı anda değişirse bulut servisi bir çakışma kopyası (`dosya (1).md`) bırakır. Açılış kontrolü bunu söyler, birleştirip sil.
- Bu bir yedek değildir: bir bilgisayarda silinen hafıza dosyası her yerde silinir. Bulut servisinin çöp kutusu ve sürüm geçmişi tek geri dönüş yoludur.
- Kişisel kullanım içindir: aynı kişinin bilgisayarları. Bir takımın aynı hafızayı paylaşması için tasarlanmadı.
