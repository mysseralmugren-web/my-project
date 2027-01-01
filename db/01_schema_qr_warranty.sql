CREATE TABLE IF NOT EXISTS invoices (
  id              UUID PRIMARY KEY,
  invoice_number  TEXT NOT NULL UNIQUE,
  client_name     TEXT NOT NULL,
  issued_date     DATE NOT NULL,
  source_channel  TEXT NOT NULL DEFAULT 'DIRECT', -- DIRECT | ETEMAD | NOON | TRENDYOL | QR_HUB
  created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS warranty_units (
  id                    UUID PRIMARY KEY,
  serial_number         TEXT NOT NULL UNIQUE,
  serial_base           TEXT NOT NULL,
  certificate_no        TEXT NOT NULL UNIQUE,
  invoice_id            UUID NOT NULL REFERENCES invoices(id) ON DELETE CASCADE,
  unit_index            INTEGER NOT NULL CHECK (unit_index >= 1),
  category_code         TEXT NOT NULL,               -- MJ | MD | OF | ED | DC | PR
  item_name             TEXT NOT NULL,
  warranty_months       INTEGER NOT NULL CHECK (warranty_months BETWEEN 1 AND 120),
  warranty_expires      DATE NOT NULL,
  status                TEXT NOT NULL DEFAULT 'PENDING_APPROVAL', -- PENDING_APPROVAL | ACTIVE | VOID | REPLACED
  client_phone_e164     TEXT,
  approved_at           TIMESTAMPTZ,
  whatsapp_notified_at  TIMESTAMPTZ,
  expiry_notice_sent_at TIMESTAMPTZ,
  created_at            TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (invoice_id, unit_index)
);

CREATE TABLE IF NOT EXISTS qr_scan_logs (
  id              BIGSERIAL PRIMARY KEY,
  serial_number   TEXT,
  query_value     TEXT NOT NULL,
  lookup_mode     TEXT NOT NULL CHECK (lookup_mode IN ('SN', 'CERT', 'INV', 'DYNAMIC')),
  ip_hash         TEXT,
  user_agent      TEXT,
  scanned_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_units_serial_base ON warranty_units (serial_base);
CREATE INDEX IF NOT EXISTS idx_units_invoice_id  ON warranty_units (invoice_id);
CREATE INDEX IF NOT EXISTS idx_warranty_expiry_due
  ON warranty_units (warranty_expires)
  WHERE status = 'ACTIVE' AND expiry_notice_sent_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_qr_scan_logs_scanned_at ON qr_scan_logs (scanned_at ASC);
CREATE INDEX IF NOT EXISTS idx_qr_scan_logs_serial_scanned
  ON qr_scan_logs (serial_number, scanned_at DESC)
  WHERE serial_number IS NOT NULL;
