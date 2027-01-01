# منظومة QR وشهادات الضمان — مصنع ميسر المقرن للأثاث والديكور

المرجع الكامل لتشغيل منظومة `https://mysseralmuqrinfactory.sa/qr` واللوحات المعدنية (السجل التجاري: `7052998890`، الرياض – حي السلي – شارع طريب، واتساب: `050 222 7034`).

## هيكل المشروع
- [`ALMUQRIN_QR_MASTER_RUNBOOK.md`](ALMUQRIN_QR_MASTER_RUNBOOK.md) — الدليل الموحّد وترتيب التنفيذ والفحص.
- `db/` — ملفات PostgreSQL (`almuqrin_factory`):
  - [`db/01_schema_qr_warranty.sql`](db/01_schema_qr_warranty.sql)
  - [`db/02_views_and_archive.sql`](db/02_views_and_archive.sql)
  - [`db/03_approval_audit.sql`](db/03_approval_audit.sql)
  - [`db/04_grants_n8n_worker.sql`](db/04_grants_n8n_worker.sql)
- `worker/` — بوابة Cloudflare Worker وWAF:
  - [`worker/wrangler.toml`](worker/wrangler.toml)
  - [`worker/src/worker.js`](worker/src/worker.js)
- `n8n/` — ملفات مسارات n8n القابلة للاستيراد مع دليل الضبط:
  - [`n8n/README.md`](n8n/README.md)
  - [`n8n/qr_warranty_intake.json`](n8n/qr_warranty_intake.json)
  - [`n8n/qr_lookup.json`](n8n/qr_lookup.json)
  - [`n8n/qr_pending.json`](n8n/qr_pending.json)
  - [`n8n/qr_approve_notify.json`](n8n/qr_approve_notify.json)
  - [`n8n/qr_expiry_alert.json`](n8n/qr_expiry_alert.json)
  - [`n8n/qr_weekly_archive.json`](n8n/qr_weekly_archive.json)
- `web/` — واجهات مستقلة بدون اعتماديات خارجية:
  - [`web/index.html`](web/index.html) — المركز الرقمي الموحّد وشهادة الضمان مع طباعة A4 (`?sn=` / `?cert=` / `?inv=` والروابط الديناميكية).
  - [`web/approve.html`](web/approve.html) — لوحة اعتماد طلبات `PENDING_APPROVAL`.
- `tools/` — اللوحة المعدنية وسكربت دمج الـ QR:
  - [`tools/amq_plate_ready_for_qr.svg`](tools/amq_plate_ready_for_qr.svg)
  - [`tools/generate_hub_plate.py`](tools/generate_hub_plate.py)

## تشغيل سريع للوحة المعدنية
```bash
pip install qrcode
python3 tools/generate_hub_plate.py
```
> لا تعتمد أي QR من صور المعاينة؛ اختبر مسح `tools/amq_plate_hub_final.svg` بعد الحفر بكاميرات iOS وAndroid قبل اعتماد الكمية.
