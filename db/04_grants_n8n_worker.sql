DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'n8n_qr_worker') THEN
    CREATE ROLE n8n_qr_worker LOGIN PASSWORD 'CHANGE_ME_STRONG_SECRET';
  END IF;
END
$$;

REVOKE ALL ON SCHEMA public FROM n8n_qr_worker;
GRANT USAGE ON SCHEMA public TO n8n_qr_worker;

REVOKE ALL ON ALL TABLES IN SCHEMA public FROM n8n_qr_worker;
GRANT SELECT, INSERT, UPDATE ON TABLE invoices, warranty_units TO n8n_qr_worker;
GRANT SELECT, INSERT, DELETE ON TABLE qr_scan_logs TO n8n_qr_worker;
GRANT INSERT ON TABLE qr_scan_logs_archive, warranty_approval_audit TO n8n_qr_worker;
GRANT SELECT ON TABLE v_pending_warranty_approvals TO n8n_qr_worker;

GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO n8n_qr_worker;
REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA public FROM n8n_qr_worker;
GRANT EXECUTE ON FUNCTION archive_old_qr_scan_logs(INTEGER, INTEGER) TO n8n_qr_worker;

ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON TABLES FROM n8n_qr_worker;
