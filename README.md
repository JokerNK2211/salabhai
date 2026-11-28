<p align="center"><img src="Store/Store-icon-300x300.png" width="128" alt="สลับให้ icon"></p>

<h1 align="center">สลับให้ (Salabhai)</h1>

<p align="center">ลืมเปลี่ยนภาษาตอนพิมพ์? กดเดียว ไม่ต้องพิมพ์ใหม่<br>
Typed in the wrong keyboard layout? Fix it with one key — no retyping.</p>

<p align="center"><a href="https://apps.microsoft.com/detail/9N56TD91JTL3"><b>ดาวน์โหลดฟรีใน Microsoft Store</b></a></p>

---

## สลับให้ทำอะไร

แอปเล็กๆ สำหรับ Windows ที่คอยดูว่าคุณพิมพ์ผิดภาษาเพราะลืมเปลี่ยนแป้นพิมพ์ (ไทย ↔ อังกฤษ แป้นเกษมณี) แล้วเสนอให้แก้ทันที

- ตั้งใจพิมพ์ `สวัสดีครับ` แต่ออกมาเป็น `l;ylfu8iy[` → กล่องเล็กเด้งใต้ข้อความ กด **Ctrl+Space** หรือคลิกคำสีเขียว
- ลืมปิด **Caps Lock** หรือกด **Shift ค้าง** (`ศซํศโ๊` → `สวัสดี`, `hELLO` → `Hello`) ก็แก้ให้ แล้วปิด Caps Lock ให้ด้วย
- สลับแป้นพิมพ์ให้อัตโนมัติ พิมพ์ต่อได้เลย
- เช็กคำอังกฤษกับตัวตรวจคำสะกดของ Windows และคำไทยกับคลังคำ PyThaiNLP — คำที่ถูกอยู่แล้ว เช่น `scroll` จะไม่ถูกเปลี่ยน
- ใช้ได้ทุกโปรแกรม ไม่ตรวจในช่องรหัสผ่าน ทำงานในเครื่องทั้งหมด ไม่ส่งสิ่งที่พิมพ์ออกไปไหน

| ปุ่ม | ทำอะไร |
|---|---|
| Ctrl+Space | เปลี่ยนข้อความตามที่เสนอ (กดซ้ำภายใน 10 วินาทีเพื่อเลิกทำ) |
| Esc | ไม่ต้องเปลี่ยน และไม่เสนอคำนี้อีก |
| Ctrl+Shift+Space | บังคับแปลงคำล่าสุด |

## ติดตั้ง

- **แนะนำ:** ติดตั้งจาก [Microsoft Store](https://apps.microsoft.com/detail/9N56TD91JTL3)
- **จากซอร์สโค้ด:** ดาวน์โหลดโปรเจกต์นี้ แล้วดับเบิลคลิก `ติดตั้ง.bat` (จะติดตั้ง [AutoHotkey v2](https://www.autohotkey.com) ให้ถ้ายังไม่มี) — รายละเอียดใน [วิธีติดตั้ง.txt](วิธีติดตั้ง.txt)

## โครงสร้างโปรเจกต์

| ไฟล์ | |
|---|---|
| `สลับให้.ahk` | ตัวแอป (AutoHotkey v2) |
| `install.ps1`, `ติดตั้ง.bat` / `uninstall.ps1`, `ถอนการติดตั้ง.bat` | ตัวติดตั้งแบบไม่ผ่าน Store |
| `Store/` | สร้างแพ็กเกจ MSIX สำหรับ Microsoft Store (`สร้างไฟล์ Store.bat`), โลโก้, poster, trailer และข้อความหน้าร้าน |
| `docs/` | ภาพและคลิปโปรโมท |

ฟอนต์ Noto Sans Thai และคลังคำ `words_th.txt` ไม่ได้เก็บใน repo — แอปและสคริปต์สร้าง Store จะดาวน์โหลดเองตอนใช้งานครั้งแรก

---

## English

Salabhai is a small Windows tray app that notices when you type Thai on the English layout (or English on the Thai Kedmanee layout), and offers to convert the text in place. Press **Ctrl+Space** or click the green suggestion; the keyboard layout switches for you. It also fixes text typed with Caps Lock on or Shift held down. Correct English words are checked against the Windows spell checker and Thai words against the PyThaiNLP word list, so valid words are left alone. Everything runs locally; password fields are never checked.

Install it from the [Microsoft Store](https://apps.microsoft.com/detail/9N56TD91JTL3), or run `ติดตั้ง.bat` to install from source (requires AutoHotkey v2).

## License

Source code: [MIT](LICENSE). Third-party components bundled in the Store package (AutoHotkey — GPL-2.0, Noto Sans Thai — SIL OFL 1.1, PyThaiNLP word list — CC0) keep their own licenses; see [Store/NOTICE.txt](Store/NOTICE.txt).

**ชื่อและไอคอน:** ชื่อ "สลับให้" (Salabhai) และไอคอนของแอป ไม่อยู่ภายใต้สัญญาอนุญาต MIT ห้ามนำไปใช้ในแอปหรือผลงานอื่น หากนำโค้ดไปพัฒนาต่อ กรุณาใช้ชื่อและไอคอนของคุณเอง

**Name and icon:** The name "สลับให้" (Salabhai) and the app icon are not covered by the MIT License and may not be used in other apps or works. If you build on this code, please use your own name and icon.

Privacy policy: https://claude.ai/artifact/QgKjdRmAwWemToKXUwgD8U · Contact: salabhai.app@gmail.com
