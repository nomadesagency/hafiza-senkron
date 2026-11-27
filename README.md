# hafiza-senkron

**TR:** Claude Code'un proje hafızasını bütün bilgisayarlarında aynı tutar. Hafıza, projenin bulut klasöründeki (Google Drive, Dropbox, iCloud Drive, OneDrive) `memory/` klasörüne taşınır, Claude'un yazdığı yerel konum oraya bağlanır. Bir bilgisayarda öğrettiğini öbürü de bilir.

**EN:** Keeps Claude Code's project memory the same on all your computers. Memory moves into a `memory/` folder inside the project's synced folder (Google Drive, Dropbox, iCloud Drive, OneDrive), and the local path Claude writes to becomes a symlink to it. What Claude learns on one machine, the others know too. Install in Claude Code with `/plugin install hafiza-senkron --marketplace nomadesagency/hafiza-senkron`, then say "hafıza senkronunu kur" (Turkish for "set up memory sync"). The setup prompt is in Turkish; Claude follows it in any language.

## Nasıl çalışır

```
~/.claude/projects/<proje-anahtarı>/memory   ──symlink──►   <proje>/memory   ◄── bulut senkronu ──►  diğer bilgisayarlar
        (Claude buraya yazar)                                (dosyalar burada)
```

- **`link.sh`**: her bilgisayarda bir kez. İlk bilgisayarda yerel hafızayı bulut klasörüne taşır. Sonrakilerde o bilgisayarın hafızasını `memory/_machine-backup-...` klasörüne kopyalar, sonra bağlar. Hiçbir şey silinmez.
- **`guard.sh`**: açılış kontrolü (SessionStart hook'u). Bağ yoksa ya da bozulduysa onarır. Birleştirilmeyi bekleyen yedekleri ve bulutun bıraktığı çakışma kopyalarını Claude'a bildirir. Her şey yolundaysa sessizdir. `.claude/settings.json` de bulutla gittiği için yeni bir bilgisayarda projeyi açmak yeterlidir.
- **`encode.py`**: Claude Code'un proje klasörüne verdiği adı birebir üretir (Türkçe karakterler ve 200 karakteri aşan yollar dahil). Claude Code bu adlandırmayı değiştirirse açılış kontrolü fark eder, onarım yapmadan uyarır.

## Kurulum

Kurulumu Claude yapar. Projeyi Claude Code'da aç, sonra üç yoldan birini seç.

**1. Plugin (önerilen):** Claude Code'a şunu yaz:

```
/plugin install hafiza-senkron --marketplace nomadesagency/hafiza-senkron
```

Yeni bir oturum aç ve **"hafıza senkronunu kur"** de. Claude Code 2.1.275'ten eskiyse kurulum iki satırdır:

```
/plugin marketplace add nomadesagency/hafiza-senkron
/plugin install hafiza-senkron@hafiza-senkron
```

Plugin yalnız kurulum için gerekir. Diğer bilgisayarlarına kurman gerekmez.

**2. Kopyala-yapıştır:** [PROMPT.md](PROMPT.md) dosyasını aç, sağ üstteki kopyala simgesine bas, Claude Code'a yapıştır.

**3. Tek satır:** Claude Code'a şunu yaz:

```
https://raw.githubusercontent.com/nomadesagency/hafiza-senkron/main/PROMPT.md adresindeki talimatı oku ve uygula.
```

Talimatı önce kendin oku. Bir adresten gelen metni uygulatmadan önce ne yazdığını bilmek iyi bir alışkanlıktır.

Claude'a yalnız "nomadesagency/hafiza-senkron reposunu kur" demek yetmez: Claude talimatı okumadan repoyu projenin içine indirmeye kalkabilir. Plugin yolu bu yüzden var.

**Diğer bilgisayarlar:** bulut senkronu bitince projeyi Claude Code'da aç. Bağ kendiliğinden kurulur.

## Gereksinimler

- macOS veya Linux (WSL dahil; Windows'un kendisi desteklenmiyor)
- `python3` (macOS'ta Command Line Tools: `xcode-select --install`)
- Projenin bulut senkronlu bir klasörde olması
- Claude Code (terminal, VS Code eklentisi veya masaüstü uygulamasının Code sekmesi)

## Nerede denendi

| Ortam | Durum |
|---|---|
| macOS + Google Drive + VS Code, üç bilgisayar | Temmuz 2026'dan beri günlük kullanımda |
| Claude Code 2.1.332, gerçek oturum | Hook bağı kurdu, Claude aynı oturumda bulut hafızasını okudu (Türkçe karakterli yol, 200+ karakterli yol) |
| Senaryo testleri | İlk bilgisayar, tekrar çalıştırma, ikinci bilgisayar + yerel hafıza, boş yerel klasör, bozuk bağ, bulut henüz inmemiş, yazma izni yok, çakışma kopyası, git alt klasörü: hepsi geçti |
| Plugin yolu | Tek satırlık kurulum çalıştı; "hafıza senkronunu kur" cümlesi skill'i açtı, script'ler plugin'den kopyalandı, bağ kuruldu |
| Dropbox, iCloud Drive, OneDrive, Linux | Aynı mekanizma, canlı denenmedi |

## Bilmen gerekenler

- Aynı hafıza dosyası iki bilgisayarda aynı anda değişirse bulut servisi bir çakışma kopyası bırakır. Açılış kontrolü bunu söyler, birleştirip silersin.
- Yedek değildir: bir bilgisayarda silinen hafıza dosyası her yerde silinir.
- Kişisel kullanım içindir (aynı kişinin bilgisayarları). Takımın ortak hafızası için tasarlanmadı.
- Projeyi kök klasöründen aç. Git deposundaysa Claude Code hafızayı deponun köküne bağlar, `memory/` da orada durur.

## Kaldırma

Proje kökünden:

```bash
L="$(bash .claude/memory-sync/link.sh --print | sed -n 's/^Local path   : //p')"
rm "$L" && cp -R memory "$L"     # bağı kaldır, hafızayı yerel konuma geri kopyala
```

Sonra `.claude/settings.json` içinden `guard.sh` hook'unu ve `.claude/memory-sync/` klasörünü sil. Bunu her bilgisayarda yap, yoksa açılış kontrolü bağı yeniden kurar. Plugin'i de kaldırmak için: `/plugin uninstall hafiza-senkron`.

## Önce oku

- "Olduğu gibi" sunulur, garanti yoktur.
- Claude Code'un iç klasör adlandırmasına dayanır. Bu davranış resmi bir ayar değildir ve değişebilir. Değişirse açılış kontrolü uyarır.
- Bağımsız bir projedir. Anthropic ile bağlantısı, onayı ya da desteği yoktur. "Claude" ve "Claude Code" Anthropic, PBC'nin ticari markalarıdır.

## Lisans

[MIT](LICENSE)

## İletişim

Issues kapalıdır. [nomadesagency.com](https://nomadesagency.com)
