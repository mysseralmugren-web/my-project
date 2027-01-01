# مسارات n8n — منظومة QR مصنع ميسر المقرن

استورد ملفات JSON التالية إلى `mysser.app.n8n.cloud` ثم اربط بيانات الاعتماد ومتغيرات البيئة:

| الملف | المسار / الجدول | الوصف |
|---|---|---|
| `qr_warranty_intake.json` | `POST /webhook/qr-warranty-request` | تحقق HMAC-SHA256 + طابع زمني، حساب تاريخ الانتهاء، Upsert للفاتورة وإدراج القطعة بحالة `PENDING_APPROVAL` |
| `qr_lookup.json` | `GET /webhook/qr/lookup` | بحث عبر `sn` (مع دعم `serial_base`) أو `cert` أو `inv`، تسجيل في `qr_scan_logs` مع `ip_hash`، إرجاع `200` أو `404` |
| `qr_pending.json` | `GET /webhook/qr/pending` | قراءة `v_pending_warranty_approvals` بعد التحقق من Bearer Token |
| `qr_approve_notify.json` | `POST /webhook/qr-warranty-approve` | تحديث `status = 'ACTIVE'` بضمان عدم التكرار، إرسال واتساب عبر Evolution API، وتسجيل التدقيق في `warranty_approval_audit` |
| `qr_expiry_alert.json` | يوميًا الساعة `09:00` | تنبيهات انتهاء الضمان قبل 30 يومًا وتحديث `expiry_notice_sent_at` |
| `qr_weekly_archive.json` | أسبوعيًا الأحد `03:00` | استدعاء `archive_old_qr_scan_logs(180, 5000)` |

## متغيرات البيئة المطلوبة في n8n
- `ALMUQRIN_HMAC_SECRET` — نفس السر المستخدم في Cloudflare Worker
- `ALMUQRIN_ADMIN_TOKEN` — رمز Bearer للمسارات الإدارية (`qr_pending` إذا استُدعي مباشرة)
- `EVOLUTION_API_BASE_URL` — رابط خادم Evolution API
- `EVOLUTION_API_INSTANCE` — اسم الجلسة/Instance الخاصة بواتساب المصنع
- `EVOLUTION_API_KEY` — مفتاح API لخادم Evolution API
- `ALMUQRIN_ADMIN_WHATSAPP` — رقم إدارة المصنع لتنبيهات انتهاء الضمان بصيغة `9665XXXXXXXX`

## بيانات الاعتماد (Credentials)
- أنشئ اتصال PostgreSQL باسم `almuqrin_postgres_n8n_qr_worker` باستخدام المستخدم `n8n_qr_worker` على قاعدة البيانات `almuqrin_factory` ثم اختره في عقد Postgres بعد الاستيراد.
- تأكد من تفعيل `crypto` في n8n إذا كان محجوبًا افتراضيًا (`NODE_FUNCTION_ALLOW_BUILTIN=crypto`) حتى تعمل دالة التحقق `HMAC-SHA256`.
