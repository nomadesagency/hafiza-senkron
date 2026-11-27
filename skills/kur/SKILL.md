---
name: kur
description: Hafıza Senkron kurulumu. Claude Code proje hafızasını projenin bulut klasöründeki memory/ klasörüne bağlar, böylece bütün bilgisayarlar aynı hafızayı paylaşır. Kullanıcı "hafıza senkronunu kur", "hafiza-senkron kur", "memory'yi Drive'a bağla", "hafızayı bilgisayarlar arasında senkronla" dediğinde kullan.
---

# Hafıza Senkron kurulumu

Kurulum adımları plugin kökündeki `PROMPT.md` dosyasındadır. Plugin kökü: `${CLAUDE_PLUGIN_ROOT}`. Bu ifade gerçek yolla değiştirilmemişse plugin kökü, bu skill klasörünün iki üst klasörüdür (`skills/kur/` → kök).

1. Plugin kökündeki `PROMPT.md` dosyasını oku.
2. Adımlarını sırayla, eksiksiz uygula. "Dur" yazan yerlerde dur ve kullanıcıya sor.
3. Adım 3'te script'leri internetten indirme: plugin kökündeki `memory-sync/` klasöründen üç dosyayı (`link.sh`, `guard.sh`, `encode.py`) projenin `.claude/memory-sync/` klasörüne kopyala. Sonra Adım 3'ün geri kalanına (dosyaları okuma) devam et.

Script'ler projenin içine kopyalanır, çünkü açılış kontrolü projenin `.claude/settings.json` dosyasından çalışır ve bulut klasörüyle diğer bilgisayarlara gider. Diğer bilgisayarlarda bu plugin'in kurulu olması gerekmez.
