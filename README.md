# 🌌 VOID SURVIVOR

[![LÖVE2D](https://img.shields.io/badge/Engine-LÖVE%2011.x-ea3160?style=for-the-badge&logo=love)](https://love2d.org/)
[![Lua](https://img.shields.io/badge/Language-Lua%205.1%20%2F%20LuaJIT-000080?style=for-the-badge&logo=lua)](https://www.lua.org/)
[![Genre](https://img.shields.io/badge/Genre-Rogue--lite%20%2F%20Horde%20Survival-purple?style=for-the-badge)]()
[![Download Windows](https://img.shields.io/badge/Download-Windows%20(EXE)-0078D6?style=for-the-badge&logo=windows)](../../releases/latest)
[![Download Love](https://img.shields.io/badge/Download-.LOVE%20(Universal)-ea3160?style=for-the-badge&logo=love)](../../releases/latest)
[![License](https://img.shields.io/badge/License-MIT-green?style=for-the-badge)](LICENSE)

**VOID SURVIVOR** adalah game *rogue-lite horde survival* bertema *dark void* berkecepatan tinggi yang dibuat dari nol menggunakan framework **[LÖVE2D](https://love2d.org/)** dalam bahasa **Lua**. Bertahanlah dari gelombang entitas kehampaan, kumpulkan *Void Shards*, tingkatkan senjata, dan kalahkan para *Void Boss*!

Game ini dirancang **100% *self-contained*** (tanpa dependensi aset eksternal) — semua grafis, efek partikel, dan efek suara disintesis secara *procedural* langsung melalui kode!

---

## 📥 Download Game (Ready to Play)

Anda tidak perlu menginstal LÖVE2D atau mengonfigurasi apa pun untuk langsung memainkan game ini!

| Versi | Format | Keterangan | Download Link |
|---|---|---|---|
| **Windows 64-bit** | `.zip` (Standalone EXE) | Ekstrak & langsung jalankan `void-survivor.exe` | [⬇️ Download Windows (.zip)](../../releases/latest) |
| **Universal (Semua OS)** | `.love` | Jalankan dengan `love void-survivor.love` | [⬇️ Download Package (.love)](../../releases/latest) |

> 💡 *Catatan: Untuk mengunduh versi rilis terbaru, kunjungi tab **[Releases](../../releases)** pada repositori ini.*

---

## 🎮 Cuplikan Fitur (Key Features)

- ⚔️ **Dynamic Horde Combat**: Gelombang musuh yang semakin intens dengan variasi jenis musuh (*Drones, Phantoms, Spitters, Brutes, Stalkers, Shielders*) dan varian *Elite*.
- 🔮 **Arsenal Senjata Beragam**:
  - **Void Bolt**: Tembakan penembus kegelapan (Starter).
  - **Flame Burst**: Semburan api area kerucut jarak dekat.
  - **Frost Shard**: Proyektil es yang memperlambat (*slow*) musuh.
  - **Lightning Orb**: Bola petir berpemandu otomatis dengan efek sambaran berantai (*chain lightning*).
  - **Void Blades**: Bilah kehampaan yang berputar mengelilingi pemain.
  - **Arcane Staff**: Serangan laser berkekuatan tinggi yang menembus segalanya.
  - **Inferno Ring**: Aura panas mematikan di sekitar pemain.
  - **Heaven's Judgment**: Serangan pilar petir dahsyat dari langit.
- 🃏 **Sistem Upgrade & Rarity**: Pilih peningkatan kartu setiap naik level dengan tier kelangkaan (*Common, Uncommon, Rare, Epic, Legendary*).
- 👹 **Multi-Phase Boss Battles**: Hadapi bos besar setiap 5 gelombang (*Void Warden, Abyss Lord, Oblivion Titan*) dengan pola serangan unik dan mode *enrage*.
- ⚡ **Void Events**: Event acak di arena seperti *Meteor Storm*, *XP Rain*, *Healing Spring*, dan *Void Rush*.
- 🏛️ **Void Forge (Meta-Progression)**: Gunakan pecahan *Void Shards* dari hasil permainan untuk membeli peningkatan permanen (*Max HP, Movement Speed, Base Damage, Magnet Range, Health Regen*).
- 🔊 **Procedural Audio & Visual FX**: Efek suara sintetis *real-time* via `love.sound.newSoundData`, *screen shake*, *damage numbers*, dan *minimap*.

---

## 🕹️ Kontrol Permainan (Controls)

| Tombol | Aksi |
|---|---|
| <kbd>W</kbd> <kbd>A</kbd> <kbd>S</kbd> <kbd>D</kbd> / <kbd>↑</kbd> <kbd>←</kbd> <kbd>↓</kbd> <kbd>→</kbd> | Menggerakkan karakter |
| <kbd>Mouse</kbd> | Membidik / Memilih kartu upgrade / Navigasi menu |
| <kbd>Space</kbd> / <kbd>Enter</kbd> | Memulai game / Konfirmasi |
| <kbd>Escape</kbd> | Pause / Resume / Kembali ke menu |
| <kbd>F</kbd> / <kbd>F11</kbd> | Toggle Mode Layar Penuh (Fullscreen) |
| <kbd>R</kbd> *(saat Pause)* | Reset / Mulai ulang ronde |
| <kbd>Q</kbd> *(saat Pause)* | Keluar ke Menu Utama |

---

## 🚀 Cara Menjalankan dari Source Code (Developer)

### Prasyarat
Pastikan Anda telah menginstal **[LÖVE (Love2D)](https://love2d.org/)** versi **11.0** atau yang lebih baru.

#### Di Windows:
- **Cara 1 (Drag & Drop)**: Tarik folder `void-survivor` dan jatuhkan ke shortcut/aplikasi `love.exe`.
- **Cara 2 (Terminal / PowerShell)**:
  ```powershell
  # Arahkan ke folder proyek, lalu jalankan:
  love .
  ```

#### Di macOS / Linux:
```bash
# macOS
open -n -a love .

# Linux
love .
```

---

## 📦 Build Standalone Executable (.EXE)

Tersedia skrip build otomatis yang akan membuat file `void-survivor.exe` dan memaketkannya ke dalam folder `dist/`:

- **Windows (Double Click)**: Jalankan file [`build.bat`](build.bat).
- **PowerShell**:
  ```powershell
  powershell -ExecutionPolicy Bypass -File .\build.ps1
  ```

Output akan otomatis tersimpan di:
- `dist/void-survivor-windows-x64/` (Folder standalone lengkap dengan DLL & `.exe`)
- `dist/void-survivor-windows-x64.zip` (Arsip siap rilis)
- `dist/void-survivor.love` (Paket universal)

---

## 📁 Struktur Proyek (Project Structure)

```text
void-survivor/
├── .github/workflows/ # CI/CD GitHub Actions untuk otomatisasi rilis .exe
│   └── release.yml
├── dist/              # Folder output hasil build (diabaikan git)
├── build.bat          # Skrip 1-klik untuk build Windows EXE
├── build.ps1          # Skrip PowerShell pembuat bundle EXE & ZIP
├── conf.lua           # Konfigurasi jendela & rendering LÖVE2D
├── main.lua           # Entry point utama (load, update, draw, input hooks)
├── constants.lua      # Konfigurasi balance, stats, tier warna, & meta forge
├── game.lua           # Game state manager & wave progression system
├── player.lua         # Entitas pemain (movement, stats, i-frames, leveling)
├── weapons.lua        # Definisi 8 senjata, auto-attack, & sinergi
├── projectile.lua     # Manajemen peluru, homing, piercing, & collision
├── enemies.lua        # AI musuh, tipe musuh, & scaling kesulitan
├── boss.lua           # Logika multi-phase Boss & pola serangan khusus
├── upgrades.lua       # Pool upgrade level-up & sistem kartu acak
├── collectibles.lua   # XP orbs, magnetisasi, & item pemulihan HP
├── events.lua         # Event lingkungan acak (Meteor, XP Rain, Healing, dll.)
├── camera.lua         # Sistem kamera dinamis, smoothing, & screen shake
├── particles.lua      # Sistem partikel prosedural (sparks, bursts, rings)
├── screeneffects.lua  # Flash layar, vignette, & transisi efek visual
├── ui.lua             # Menu HUD, minimap, upgrade overlay, & Forge UI
└── audio.lua          # Generator sintesis audio prosedural tanpa file eksternal
```

---

## ⚙️ Kustomisasi & Modding

Ingin mengubah *balance*, kecepatan karakter, atau menambahkan senjata baru?
- Buka [`constants.lua`](constants.lua) untuk mengubah stat dasar, probabilitas drop, batas gelombang bos, dan harga Forge.
- Buka [`weapons.lua`](weapons.lua) untuk melihat bagaimana senjata baru didaftarkan melalui fungsi `Weapons.define()`.

---

## 📜 Lisensi (License)

Proyek ini dirilis di bawah lisensi [MIT License](LICENSE) — bebas digunakan, dimodifikasi, dan didistribusikan.
