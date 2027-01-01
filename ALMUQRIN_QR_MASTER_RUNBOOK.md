# الدليل الموحّد لتطبيق وتنفيذ منظومة QR واللوحات المعدنية — مصنع ميسر المقرن

> المرجع التشغيلي الرسمي لـ **مصنع ميسر المقرن للأثاث والديكور**  
> الرابط الرسمي: https://mysseralmuqrinfactory.sa/qr  
> السجل التجاري: `7052998890`  
> العنوان: الرياض – حي السلي – شارع طريب  
> واتساب: `050 222 7034` (`+966502227034`)

## 0. ترتيب التنفيذ الموصى به
1. تشغيل ملفات قاعدة البيانات (`db/01` إلى `db/04`) على `almuqrin_factory`.
2. استيراد ملفات n8n (`n8n/*.json`) في `mysser.app.n8n.cloud` وضبط متغيرات البيئة والأسرار وبيانات اعتماد PostgreSQL وEvolution API.
3. تفعيل قواعد Cloudflare WAF وRate Limiting، ثم ضبط أسرار Worker وتنفيذ `npx wrangler deploy`.
4. رفع `web/index.html` إلى `/qr/` و`web/approve.html` إلى المسار الإداري المحمي.
5. تشغيل فحوصات ما بعد النشر واختبار ازدواجية الاعتماد (Idempotency).
6. توليد لوحات SVG الموحّدة أو المخصصة عبر `tools/generate_hub_plate.py` واختبار مسحها بكاميرات iOS وAndroid قبل اعتماد الكمية.

---

## 1. قاعدة البيانات (PostgreSQL — `almuqrin_factory`)
- [`db/01_schema_qr_warranty.sql`](db/01_schema_qr_warranty.sql) — الجداول الأساسية (`invoices`, `warranty_units`, `qr_scan_logs`) والفهارس.
- [`db/02_views_and_archive.sql`](db/02_views_and_archive.sql) — عرض `v_pending_warranty_approvals`، جدول `qr_scan_logs_archive`، ودالة `archive_old_qr_scan_logs`.
- [`db/03_approval_audit.sql`](db/03_approval_audit.sql) — جدول سجل التدقيق `warranty_approval_audit`.
- [`db/04_grants_n8n_worker.sql`](db/04_grants_n8n_worker.sql) — صلاحيات الدور التشغيلي `n8n_qr_worker` بأقل امتيازات ممكنة (غيّر `CHANGE_ME_STRONG_SECRET` قبل التنفيذ).

---

## 2. بوابة Cloudflare Worker وWAF
- [`worker/wrangler.toml`](worker/wrangler.toml) — إعدادات النشر والمسارات `mysseralmuqrinfactory.sa/api/qr/*`.
- [`worker/src/worker.js`](worker/src/worker.js) — بوابة API مع CORS وتوقيع HMAC-SHA256 وتحقق Bearer Token للمسارات الإدارية.

### قاعدة Cloudflare WAF (حظر الطلبات غير الموقّعة)
```text
(
  http.request.uri.path contains "/webhook/qr-warranty-request"
  or http.request.uri.path contains "/webhook/qr-warranty-approve"
)
and (
  http.request.method ne "POST"
  or len(http.request.headers["x-signature-hmac-sha256"][0]) lt 64
  or len(http.request.headers["x-timestamp"][0]) lt 10
)
```

### قاعدة Rate Limiting لـ `/api/qr/lookup`
- `GET /api/qr/lookup` بحد **30 طلب/دقيقة لكل IP**.

---

## 3. مسارات n8n (المجلد `n8n/`)
1. [`n8n/qr_warranty_intake.json`](n8n/qr_warranty_intake.json): `POST /webhook/qr-warranty-request` — تحقق HMAC-SHA256 + طابع زمني، حساب تاريخ الانتهاء، Upsert للفاتورة وإدراج القطعة بحالة `PENDING_APPROVAL`.
2. [`n8n/qr_lookup.json`](n8n/qr_lookup.json): `GET /webhook/qr/lookup` — بحث عبر `sn` (مع دعم `serial_base`) أو `cert` أو `inv`، تسجيل أثر الفحص في `qr_scan_logs` مع `ip_hash`، وإرجاع `200` أو `404`.
3. [`n8n/qr_pending.json`](n8n/qr_pending.json): `GET /webhook/qr/pending` — قراءة `v_pending_warranty_approvals` (مع التحقق من Bearer Token).
4. [`n8n/qr_approve_notify.json`](n8n/qr_approve_notify.json): `POST /webhook/qr-warranty-approve` — تحديث `status = 'ACTIVE'` بشرط `AND u.status IS DISTINCT FROM 'ACTIVE' AND u.whatsapp_notified_at IS NULL`، إرسال واتساب عبر Evolution API إلى `9665XXXXXXXX`، وتسجيل التدقيق في `warranty_approval_audit`.
5. [`n8n/qr_expiry_alert.json`](n8n/qr_expiry_alert.json): فحص يومي `09:00` لتنبيهات انتهاء الضمان قبل 30 يومًا.
6. [`n8n/qr_weekly_archive.json`](n8n/qr_weekly_archive.json): أرشفة أسبوعية الأحد `03:00` عبر `archive_old_qr_scan_logs(180, 5000)`.

راجع [`n8n/README.md`](n8n/README.md) لقائمة متغيرات البيئة وبيانات الاعتماد المطلوبة بعد الاستيراد.

---

## 4. الواجهات (`web/`)
- [`web/index.html`](web/index.html): المركز الرقمي الموحّد للمصنع (`/qr`) مع:
  - بطاقة الهوية الرسمية وروابط واتساب (`050 222 7034`) والاتصال والموقع.
  - بحث تلقائي عن شهادة الضمان عبر `?sn=` أو `?cert=` أو `?inv=` مع ربط `CONFIG.api.lookupUrl` وسقوط آمن للروابط الديناميكية.
  - نموذج طلب شهادة ضمان وتوليد سيريال `AMQ-YY-CAT-INV-UNIT-CHK` مع تطبيع الجوال إلى `9665XXXXXXXX` وربط `CONFIG.api.issueWebhookUrl`.
  - شهادة ضمان مع طباعة A4 نظيفة (`#certPrintSignoff`) وإخفاء عناصر الواجهة الأخرى أثناء الطباعة.
- [`web/approve.html`](web/approve.html): لوحة اعتماد إدارية لطلبات `PENDING_APPROVAL` تدعم التحديد الجماعي والاعتماد الفردي عبر `/api/qr/pending` و`/api/qr/approve`.

---

## 5. اللوحة المعدنية (`tools/`)
- [`tools/amq_plate_ready_for_qr.svg`](tools/amq_plate_ready_for_qr.svg): قالب مقاس `120 × 80 مم` (أسود مطفي + حفر فايبر + طبقة قص وثقب حمراء `LAYER_CUT_DRILL`).
- [`tools/generate_hub_plate.py`](tools/generate_hub_plate.py): سكربت توليد اللوحة الموحّدة `amq_plate_hub_final.svg` برابط `https://mysseralmuqrinfactory.sa/qr` (مستوى تصحيح خطأ `H`).

> **تنبيه قبل اعتماد الحفر:** لا تعتمد أي QR مرسوم في صورة معاينة؛ استخدم دائمًا `amq_plate_hub_final.svg` المولّد بمكتبة `qrcode` واختبر مسح عيّنة فعلية بكاميرات iOS وAndroid بعد الحفر.

---

## 6. النشر والفحص السريع
```bash
cd worker
npx wrangler secret put ALMUQRIN_HMAC_SECRET
npx wrangler secret put ALMUQRIN_ADMIN_TOKEN
npx wrangler deploy
```

### فحص المسارات بعد النشر (PowerShell)
```powershell
$Base = "https://mysseralmuqrinfactory.sa"
Invoke-WebRequest -Method GET -Uri "$Base/api/qr/lookup?sn=NONEXISTENT-00" -SkipHttpErrorCheck
Invoke-WebRequest -Method GET -Uri "$Base/api/qr/pending" -SkipHttpErrorCheck
Invoke-WebRequest -Method GET -Uri "$Base/api/qr/pending" -Headers @{ Authorization = "Bearer $($env:ALMUQRIN_ADMIN_TOKEN)" } -SkipHttpErrorCheck
```
