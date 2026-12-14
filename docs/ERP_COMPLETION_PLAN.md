# ABO SALAH COMMERCE — ERP completion plan

## Verified current baseline
- GitHub repository: `abosalahcommerce/ABOSALAH`, default branch `main`.
- Supabase project: `Abo salah` (`penhshvoonqdwrmjvgwl`), status ACTIVE_HEALTHY.
- Existing public tables: profiles, invoices, invoice_items, products, stock_movements, invoice_attachments, audit_log, customers, suppliers, invoice_item_rolls, staff_members, staff_attendance, staff_payroll_entries.
- Existing live data observed: 137 customers, 6 staff, 5 profiles. No invoice rows were returned in the table summary.
- Existing web app already supports customer/supplier CRUD, invoice create/edit/archive, invoice PDF/print, invoice attachments, date-specific staff attendance, staff advances/withdrawals, and CSV invoice export.
- Existing Android wrapper opens the web app; it is not a separate native ERP client.

## Scope to complete
1. Finance & treasury: chart of accounts, cashboxes, bank accounts, e-wallets, receipts/payments/transfers, received/issued post-dated cheques, expense categories, expenses and staff meals.
2. Double-entry accounting: journal headers/lines, explicit balanced posting, audit trail, general ledger, trial balance, income statement and balance sheet.
3. Party ledgers: customer and supplier opening balances, credit sales/purchases, allocations, receipts and payment aging.
4. Staff: payroll settlement, advances, deductions, attendance wage accrual, meals and external staff costs, with dated historical entry support.
5. Inventory: product catalog, locations/warehouses, stock counts, movements, roll/length tracking, purchase/sale/return posting, reorder alerts.
6. Documents & exports: invoice print/PDF, period-based Excel workbooks with separate sheets, CSV/XLSX export, validated Excel import and backup/restore.
7. Integrations: Google Drive backup, Calendar/Tasks reminders, Gmail statements and invoice delivery, optional Contacts sync, Canva branded invoice/report templates. Never store OAuth tokens or service secrets in browser code.
8. Access & audit: role matrix, RLS review, soft delete/void/reversal instead of deleting posted accounting records, immutable audit history.

## Safe delivery sequence
- Phase 1: additive finance schema proposal and review (this branch).
- Phase 2: implement finance screens and RPCs; connect every posted cash/bank/wallet/check movement to balanced journal entries exactly once using source-type/source-id idempotency.
- Phase 3: party subledgers, credit balances, staff payroll settlement, expense/meal workflows.
- Phase 4: inventory and invoice posting/reversal integration; verify stock movement idempotency.
- Phase 5: import/export center, XLSX/PDF, Google and Gmail workflows, Canva templates.
- Phase 6: automated tests, RLS/security checks, staging acceptance, then production rollout.

## Critical controls
- No live migration is applied by this proposal.
- No existing customer, staff, profile, invoice, or stock data is deleted or rewritten.
- Never auto-post an invoice or payment until the account mapping and approval workflow are agreed and tested.
- Never treat a cheque as cash before clearing; keep due-date and bounced states.
- Never record a staff meal both as a standalone expense and again as a payroll deduction.
- Every posted journal must balance and each source event must create no more than one journal.
- Reconcile opening balances before enabling financial statements.
- Gmail/Google/Canva integrations require the user to complete OAuth/connection and approve outbound actions.
