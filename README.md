# ON Token Switch — Downloads

Installer resmi untuk **ON Token Switch**: pindah harness AI (Claude Code, Codex, OpenCode, Pi, OMP, OpenClaw, Hermes, Kimi, …) dari provider official ke **ON Token** sekali klik saat quota 5 jam / mingguan habis, lalu kembali ke official tanpa merusak config-mu.

| Perangkat | Unduhan |
| --- | --- |
| Windows 64-bit | `ON.Token.Switch_<versi>_x64-setup.exe` |
| Windows ARM (Surface, Snapdragon) | `ON.Token.Switch_<versi>_arm64-setup.exe` |
| macOS (Apple Silicon dan Intel) | `ON.Token.Switch_<versi>_universal.dmg` |
| Ubuntu / Debian | `ON.Token.Switch_<versi>_amd64.deb` |
| Linux lain (AppImage) | `ON.Token.Switch_<versi>_amd64.AppImage` |

Buka [**Releases**](../../releases/latest) untuk versi terbaru, langkah memasang, cara membuka aplikasi yang belum ditandatangani di macOS/Windows, dan `SHA256SUMS` untuk memverifikasi unduhan.

Source code tidak dipublikasikan. Aplikasi ini merupakan pengembangan dari [cc-switch](https://github.com/farion1231/cc-switch) (MIT License).

## macOS: pasang tanpa dialog Gatekeeper

Ingin tanpa dialog sama sekali? Pasang lewat Terminal — satu baris ini mengunduh rilis terbaru, memverifikasi `SHA256SUMS`, memasang ke `/Applications`, lalu langsung membuka aplikasinya tanpa dialog apa pun:

```bash
curl -fsSL https://raw.githubusercontent.com/priaculun/ontoken-switch-releases/main/install.sh | bash
```

`install.sh` hanya jalan di macOS, memeriksa checksum sebelum mengganti apa pun, dan menyimpan aplikasi lama sampai yang baru benar-benar terpasang.

Kalau lebih suka DMG lewat browser, itu tetap bisa: saat pertama dibuka macOS menolak dengan tombol **Done**, lalu buka **System Settings → Privacy & Security → Open Anyway**. Persetujuan itu diingat, jadi setelahnya aplikasi terbuka normal.
