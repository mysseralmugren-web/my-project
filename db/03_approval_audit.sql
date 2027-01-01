CREATE TABLE IF NOT EXISTS warranty_approval_audit (
  id                  BIGSERIAL PRIMARY KEY,
  unit_id             UUID REFERENCES warranty_units(id) ON DELETE SET NULL,
  serial_number       TEXT NOT NULL,
  previous_status     TEXT,
  new_status          TEXT NOT NULL,
  already_active      BOOLEAN NOT NULL DEFAULT FALSE,
  whatsapp_sent       BOOLEAN NOT NULL DEFAULT FALSE,
  recipient_phone     TEXT,
  actor_label         TEXT NOT NULL DEFAULT 'ADMIN_PORTAL',
  request_ip_hash     TEXT,
  idempotency_key     TEXT,
  notes               TEXT,
  created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_warranty_audit_serial_created
  ON warranty_approval_audit (serial_number, created_at DESC);
