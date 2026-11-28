# นโยบายความเป็นส่วนตัว — สลับให้ (Salabhai)

มีผลตั้งแต่ 5 ตุลาคม 2026 · ปรับปรุงล่าสุด 28 พฤศจิกายน 2026

**สรุป:** ทำงานในเครื่องเท่านั้น · ไม่เก็บสิ่งที่พิมพ์ · ไม่มีบัญชี ไม่มีโฆษณา ไม่มีการติดตาม · ซอร์สโค้ดเปิดให้ตรวจสอบได้ใน repo นี้

## แอปนี้ทำอะไร
สลับให้ ตรวจดูข้อความที่คุณพิมพ์ เพื่อหาคำที่พิมพ์ผิดภาษาเพราะลืมเปลี่ยนแป้นพิมพ์ (ไทย ↔ อังกฤษ) หรือลืมปิด Caps Lock แล้วเสนอให้แก้ให้ โดยไม่ต้องลบแล้วพิมพ์ใหม่

## ข้อมูลที่แอปเข้าถึง
- **สิ่งที่พิมพ์:** แอปอ่านตัวอักษรที่คุณพิมพ์ในบรรทัดปัจจุบัน (ไม่เกิน 300 ตัวอักษร) เพื่อตรวจคำล่าสุด ข้อมูลนี้อยู่ในหน่วยความจำเท่านั้น และถูกล้างทุกครั้งที่คุณกด Enter, คลิกเมาส์, กดลูกศร หรือเปลี่ยนหน้าต่าง
- **ช่องรหัสผ่าน:** แอปไม่ตรวจในช่องรหัสผ่าน ทั้งในโปรแกรม Windows และในเว็บ (ตรวจผ่าน Windows UI Automation) รวมถึงโปรแกรมจัดการรหัสผ่านที่ตั้งไว้ในรายการยกเว้น
- **ตำแหน่งเคอร์เซอร์:** ใช้เพื่อแสดงกล่องข้อเสนอใต้ข้อความที่พิมพ์
- **ตัวตรวจคำสะกดของ Windows:** ใช้เช็กว่าเป็นคำภาษาอังกฤษที่สะกดถูกหรือไม่ การเช็กนี้เกิดขึ้นในเครื่องของคุณ

## ข้อมูลที่บันทึกลงเครื่อง
แอปบันทึกไฟล์ต่อไปนี้ไว้ในโฟลเดอร์ `%LOCALAPPDATA%\Salabhai` บนเครื่องของคุณเท่านั้น
- `salabhai.ini` การตั้งค่า เช่น โหมด และการเปิด/ปิดการตรวจจับ
- `ignore.txt` คำที่คุณกด Esc หรือเลิกทำ เพื่อไม่ให้เสนอคำนั้นอีก คุณเปิดดูและลบได้ตลอดเวลา

แอปไม่บันทึกประวัติข้อความที่คุณพิมพ์

## การเชื่อมต่ออินเทอร์เน็ต
แอปไม่ส่งข้อมูลใดๆ ของคุณออกไป หากฟอนต์หรือคลังคำไทยไม่ได้มากับแอป แอปจะดาวน์โหลดไฟล์สาธารณะเหล่านี้จาก GitHub (ฟอนต์ Noto Sans Thai และคลังคำของโครงการ PyThaiNLP) โดยไม่มีการส่งข้อมูลการพิมพ์

## การแบ่งปันข้อมูล
เราไม่ขาย ไม่แบ่งปัน และไม่ได้รับข้อมูลส่วนบุคคลของคุณ เพราะข้อมูลไม่เคยออกจากเครื่องของคุณ

## การลบข้อมูล
ถอนการติดตั้งแอปจาก Settings > Apps หรือลบโฟลเดอร์ `%LOCALAPPDATA%\Salabhai`

## ติดต่อ
salabhai.app@gmail.com หรือเปิด [Issue](https://github.com/JokerNK2211/salabhai/issues)

---

# Privacy Policy — Salabhai

Effective October 5, 2026 · Last updated November 28, 2026

**Summary:** runs on your PC only · typed text is never stored or sent · no account, ads or tracking · the source code is open for review in this repository.

## What the app accesses
- **Keystrokes:** the characters typed on the current line (up to 300), held in memory only, to check the most recent word. The buffer is cleared on Enter, mouse clicks, arrow keys and window changes.
- **Password fields:** password fields in Windows apps and on web pages (detected through Windows UI Automation), and excluded password-manager apps, are never checked.
- **Caret position:** used to place the suggestion box under your text.
- **Windows Spell Checking API:** used on your PC to check whether a word is valid English.

## What is stored
Only settings (`salabhai.ini`) and words you chose to ignore (`ignore.txt`), in `%LOCALAPPDATA%\Salabhai` on your PC. Typed text is never saved.

## Network
The app never sends your data anywhere. If the font or Thai word list is missing, it downloads these public files from GitHub. No typing data is transmitted.

## Sharing
We do not collect, sell or share personal data. Nothing leaves your device.

## Deleting data
Uninstall the app from Settings > Apps, or delete `%LOCALAPPDATA%\Salabhai`.

## Contact
salabhai.app@gmail.com or open an [issue](https://github.com/JokerNK2211/salabhai/issues).
