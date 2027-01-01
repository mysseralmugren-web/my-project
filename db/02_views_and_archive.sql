CREATE OR REPLACE VIEW v_pending_warranty_approvals AS
SELECT
  u.serial_number,
  u.certificate_no,
  i.invoice_number,
  i.client_name,
  u.category_code,
  u.item_name,
  u.warranty_months,
  u.warranty_expires,
  u.client_phone_e164,
  u.created_at
FROM warranty_units u
JOIN invoices i ON i.id = u.invoice_id
WHERE u.status = 'PENDING_APPROVAL'
ORDER BY u.created_at ASC;

CREATE TABLE IF NOT EXISTS qr_scan_logs_archive (
  LIKE qr_scan_logs INCLUDING DEFAULTS INCLUDING CONSTRAINTS
);

CREATE INDEX IF NOT EXISTS idx_qr_scan_logs_archive_scanned_at
  ON qr_scan_logs_archive (scanned_at);

CREATE OR REPLACE FUNCTION archive_old_qr_scan_logs(
  p_retention_days INTEGER DEFAULT 180,
  p_batch_limit    INTEGER DEFAULT 5000
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
  v_moved BIGINT := 0;
BEGIN
  IF p_retention_days < 1 THEN
    RAISE EXCEPTION 'p_retention_days must be >= 1';
  END IF;

  WITH moved AS (
    DELETE FROM qr_scan_logs
    WHERE id IN (
      SELECT id
      FROM qr_scan_logs
      WHERE scanned_at < (NOW() - make_interval(days => p_retention_days))
      ORDER BY scanned_at ASC
      LIMIT p_batch_limit
    )
    RETURNING *
  ),
  inserted AS (
    INSERT INTO qr_scan_logs_archive
    SELECT * FROM moved
    ON CONFLICT (id) DO NOTHING
    RETURNING 1
  )
  SELECT COUNT(*) INTO v_moved FROM inserted;

  RETURN v_moved;
END;
$$;
