# ABO SALAH COMMERCE — Full ERP scope and staged activation plan

## Product objective
Deliver one integrated Arabic-first ERP for web and the existing Android WebView wrapper. Supabase is the single source of truth. Excel is an import/export and backup format, not a second live database. Preserve current users, customer records, staff records, invoices, attachments and audit history.

## Delivery boundary agreed with the owner
**The complete operational, financial, accounting, reporting and integration system is to be built now. Physical stocktaking and bulk entry of the actual warehouse catalogue/opening quantities are deferred to a later stage.**

Before stocktake, the application must run in **Pre-stocktake mode**:
- Sales, purchases, returns, customer/supplier accounts, payments, treasury, expenses, payroll, attendance, reporting, document printing and integrations remain usable.
- Product catalogue, warehouse/location structure, units, roll/length attributes, stock movement ledger, purchase/sale/return stock posting, stocktake workflow and opening-balance import are designed and implemented.
- Inventory quantities and valuation are explicitly marked **not initialized / not verified** until the owner completes stocktake and approves opening balances.
- Do not invent stock quantities, silently assume zero stock, block non-inventory accounting workflows, or display an inaccurate available-to-sell quantity.
- If a sale/purchase needs an item before stocktake, allow recording the commercial document and financial/party accounting according to permissions, but flag inventory fulfillment as pending/unverified. Do not create a false stock issue or cost of goods sold.
- After the owner completes physical count and approves the opening inventory, enable live availability, reservations, stock deduction, cost of goods sold, reorder alerts and stock valuation prospectively. Keep the pre-activation documents and audit trail intact.
- Provide a controlled cutover: count date/time, warehouse, item/unit/roll details, counted quantity, valuation method and cost, variance review, approval, immutable opening movement batch, reconciliation report and rollback/reversal procedure.

## Verified current baseline
- GitHub repository: `abosalahcommerce/ABOSALAH`, default branch `main`.
- Supabase project: `Abo salah` (`penhshvoonqdwrmjvgwl`), status ACTIVE_HEALTHY at last inspection.
- Existing public tables: profiles, invoices, invoice_items, products, stock_movements, invoice_attachments, audit_log, customers, suppliers, invoice_item_rolls, staff_members, staff_attendance, staff_payroll_entries.
- Last inspected live data counts: 137 customers, 6 staff, 5 profiles. Counts can change; query live before migration.
- Existing UI includes customer/supplier CRUD, invoice create/edit/archive, print/PDF, attachments, date-specific staff attendance and dated staff payroll/advance/daily-withdrawal entries, invoice CSV export.
- Existing Android app is a wrapper for the web app; keep responsive layouts and keyboard-friendly mobile workflows.
- Do not assume that a repository branch or proposal has been deployed to production.

## Functional scope to build

### 1. Sales, purchasing, returns and parties
- Customers and suppliers master data, create/edit/archive, search and duplicate checks.
- Customer/supplier selectors must be searchable dropdowns displayed directly below the name field (not hidden by the mobile keyboard); allow adding a new customer/supplier from sale, purchase and return flows.
- Sales, purchases, customer returns and supplier returns with invoice number, editable transaction date (including past dates), line items, units, quantities, unit price, discounts/tax if configured, notes, attachments and totals.
- Support fabric rolls/tops: sequential roll numbering, length per roll, aggregate length and validation that roll lengths equal line quantity. Preserve quick-entry UX: add-roll control next to roll list and the add-item action below the line-item length fields.
- Edit and void/archive invoices with audit trail and appropriate financial/inventory reversal rules. Never physically delete posted accounting events.
- Print invoice and save/print PDF, with Arabic RTL layout and company identity.
- Party account statements, opening balances, debit/credit movements, aging, due dates, allocations and reconciliation.

### 2. Treasury and payment instruments
- Separate cashboxes and cash transfers between them.
- Bank accounts, bank deposits/withdrawals/transfers and reconciliation.
- Electronic wallets and transfers between wallets/banks/cashboxes.
- Receipts and payments linked to customer/supplier/staff/expense/invoice with payment method and date.
- Cheques received and issued: cheque number, bank, drawer/payee, issue date, due date, amount, linked party and lifecycle (in hand, deposited, cleared, bounced, cancelled). A post-dated cheque is not cash until cleared.
- Daily cash position, account balances, cashier closing, movement search and period filters.
- Prevent double counting transfers: source and destination legs are one transfer event, not revenue/expense.

### 3. Full accounting
- Configurable chart of accounts and account groups.
- Double-entry journal, journal lines, posting/reversal, general ledger, trial balance, income statement, balance sheet and cash flow.
- Automatic accounting mappings for approved sales/purchases/returns, receipts/payments, payroll, expenses, bank/wallet fees and cleared cheques.
- Each source event creates at most one journal entry using unique source_type/source_id idempotency. Posted entries are immutable; corrections use linked reversal and replacement.
- Journal posting must balance; prevent posting to inactive/control accounts incorrectly.
- Customer/supplier subledgers must reconcile to their control accounts.
- Opening balances and financial statements remain provisional until the owner enters and reconciles opening balances.
- No hard-coded assumed opening balances, account mappings or tax rates.

### 4. Expenses, managers, workers and meals
- Expense categories and daily expense entry with date, amount, payment source, vendor/payee, description, attachment and notes.
- Distinguish operating, external, staff, management, meals and other expense scopes.
- Record manager/administrator allowances, payments and advances separately from worker payroll.
- Worker records, daily wage, attendance and absence by any selected historical date, daily withdrawals, advances, deductions, bonuses and payroll settlement.
- Worker daily expenses/outlays paid on their behalf, with receipt/attachment and classification; distinguish employee advance from reimbursable expense.
- Meal register by date, meal type, quantity, unit cost, total, staff/crew and expense link. Do not double-post meal cost through both expense and payroll.
- Payroll period, attendance calculation, adjustments, payslip, approval and payment settlement. Keep editable history with audit log.

### 5. Inventory — architecture now, physical stocktake later
- Item catalogue with SKU/barcode, category, description, unit, supplier, cost, selling price and active state.
- Warehouses/locations, stock movement ledger, transfers, adjustments, damaged/returned goods, reservations and stocktake.
- Roll/length-specific tracking and unit conversions.
- Purchases, sales and returns integrate with inventory using idempotent movements, only after inventory activation.
- Inventory valuation method selected and documented before opening balances; weighted average/FIFO choice must not be guessed.
- Pre-stocktake mode must visibly label quantities/valuation as uninitialized, suppress misleading available-stock figures and avoid COGS posting.
- Stocktake import/template, duplicate/SKU validation, variance report, approvals and immutable opening batch.
- Post-cutover reorder thresholds and low-stock alerts.

### 6. Excel, PDF, backup and reports
- Central data exchange center: export selected module or all modules, single XLSX workbook with separate worksheets or separate files.
- Date-range filters, selected columns, totals, Arabic-friendly headers, CSV/XLSX and PDF where appropriate.
- Templates for customers, suppliers, items, opening stock, attendance, payroll, expenses, cheques and transactions.
- Import Excel with preview, column mapping, validation, duplicate detection, row-level errors and explicit confirmation before writing.
- Full backup/restore plan, scheduled backup to Google Drive after authorization, backup history and restore verification.
- Reports for sales/purchases/returns, gross margins only when inventory cost is reliable, party balances/aging, cash/bank/wallet, cheques due, expenses, staff attendance/payroll, journals, trial balance, P&L, balance sheet and inventory after stock activation.

### 7. Google, Gmail, notifications and Canva
- Google Drive: scheduled backup and document archive; no public exposure of private invoices.
- Google Calendar: reminders for cheque due dates, customer/supplier dues, payroll and important tasks.
- Google Tasks: follow-up tasks and operational reminders.
- Gmail: send invoices/PDFs, statements, payment reminders and reports; support draft/preview and explicit owner approval before outbound sends.
- Google Contacts: optional party contact sync with conflict handling; ERP remains source of truth.
- Google Sheets: optional export/sync, not a second writable ledger.
- Notifications: in-app alerts and authorized email/calendar reminders for due cheques, overdue balances, approvals, low stock after stock activation and backup failures.
- Canva: branded invoice/report/marketing templates and business identity assets; design outputs must not alter accounting data.
- OAuth integrations must use secure server-side/connector authorization; never put service-role keys, OAuth secrets or refresh tokens in browser code. Clearly show connected/disconnected/error state.

### 8. Users, roles, audit and usability
- Roles: owner/admin, accountant, warehouse operator and any additional manager role; granular permissions for view/create/edit/approve/post/export/manage users.
- RLS policies must reflect actual roles and ownership, not merely require authenticated access.
- Audit trail for create/edit/archive/approve/post/reverse/export/import and sensitive settings.
- Soft delete/archive for operational master records; immutable posted accounting and stock ledgers.
- Mobile-first Arabic RTL forms, stable date pickers allowing past dates, dropdowns below fields, large accessible controls and no dropdown obscured by keyboard.
- Fast data entry: keep add controls close to the last relevant field and preserve roll numbering/length validation.
- Responsive performance, search, pagination and helpful empty states.

## Implementation sequence (stocktaking intentionally last)

### Phase A — Foundation and safeguards
- Inspect and document the live schema, current RLS, roles, triggers, RPCs and app workflows.
- Add feature flags for inventory activation and opening-balance status.
- Build migration/test environment and backup/restore verification.
- Resolve critical security findings before exposing new finance tables.

### Phase B — Core operations and documents
- Complete customer/supplier workflows, invoices, returns, edits/voids, dated transactions, roll entry UX, attachments, PDF and audit.
- Validate all mobile/web flows against existing records.

### Phase C — Treasury and accounting
- Build chart of accounts, cashboxes, banks, wallets, receipts, payments, transfers, cheques, expenses and journal workflows.
- Implement idempotent accounting posting and reversals, statements, trial balance and financial statements.
- Test reconciliation and period closing.

### Phase D — Staff and management
- Complete attendance, daily withdrawals, advances, reimbursements, daily worker expenses, manager payments, meals, payroll approval and settlement.
- Connect approved payroll/expense transactions to treasury and journals once only.

### Phase E — Reporting, Excel and integrations
- Build XLSX workbook/export/import center, PDF reports, backups and restore verification.
- Connect Drive, Calendar, Tasks, Gmail, Contacts/Sheets if authorized, notifications and Canva assets.
- Test each integration independently and show its actual connection status.

### Phase F — Inventory technical readiness (without physical count)
- Complete catalogue/schema, warehouses, movement logic, roll/length model, inventory accounting mappings, import template and stocktake approval/cutover tools.
- Test using synthetic/staging data only; do not enter assumed real stock.
- Keep production inventory feature disabled and quantities uninitialized.

### Phase G — Owner stocktake and activation (later, separate owner-approved stage)
- Owner performs physical count and supplies catalogue/opening quantities/costs by warehouse and roll.
- Import, validate duplicates and units, reconcile valuation and variances, review and approve.
- Post opening inventory batch, enable inventory, then begin prospective stock reservations/deductions/COGS/reorder alerts.
- Keep a clear cutoff date and report pre-cutover commercial transactions separately from post-cutover stock movements.

## Non-negotiable acceptance tests
1. Existing customer/staff/profile data survives migrations unchanged.
2. Sales/purchase/return documents can be entered with a past date and edited/voided with audit.
3. Party selector works on mobile and is not embedded in/covered by the keyboard.
4. Roll lengths equal line quantity; roll numbers remain sequential after add/delete.
5. PDF/print and Excel export produce correct Arabic labels and totals.
6. Every receipt/payment/transfer/cheque/expense/payroll event is reflected exactly once in its ledger and journals.
7. Every posted journal balances; reversals preserve history.
8. Cash/bank/wallet transfers do not create income or expenses.
9. Post-dated cheque is excluded from cash until cleared; bounced cheque reverses/updates its accounting treatment.
10. Customer/supplier control accounts reconcile with subledgers.
11. Payroll, daily withdrawals, worker outlays and meals do not double-count.
12. Inventory remains visibly uninitialized and does not show fake zero/available quantities or post COGS before approved stocktake.
13. Inventory activation requires owner approval and reconciled opening stock; opening batch is auditable and reversible.
14. Unauthorized roles cannot access financial data; RLS tests cover read/write/update/delete.
15. Gmail/Google/Canva show real connection status; no outbound email or external sync occurs without authorization.
16. Backup can be restored and verified in a non-production environment before enabling scheduled production backups.

## Safety and deployment rules
- No production SQL deployment until schema/RLS/account mappings have been reviewed and tested in staging.
- No destructive rewrite of existing data.
- Do not merge a draft proposal as if it were a finished ERP implementation.
- Do not claim a feature is live until UI, database, permissions, integration and acceptance test all pass.
- Keep inventory feature flag disabled until the owner completes and approves stocktake.



## Owner-provided initial product catalog reference (2026)

The owner supplied two 2026 price-list images. Treat these as product-master and price-reference data only; they are NOT a stocktake and must not create stock quantities, opening balances, stock movements, reservations, or COGS.

### Fabric catalog (prices in EGP; pricing unit not specified in source and must remain configurable/unconfirmed)

| Item | Width | Ounces/weight | Shrinkage length | Shrinkage width | Reference price EGP |
|---|---:|---:|---:|---:|---:|
| أمريكي ثابت | 180 | 11.5 | 4 | 0 | 168 |
| أمريكي ليكرا | 163 | 12.5 | 2 | 10 | 165 |
| صيني T1 | 180 | 12.5 | 5 | 0 | 170 |
| هندي ثابت | 190 | 11 | 2 | 0 | 168 |
| هندي ليكرا | 190 | 11 | 0 | 3 | 160 |
| هندي كازين | 170 | 7.5 | 2 | 0 | 135 |
| ميلتون قطن - سفنجي | — | — | — | — | 335 |
| ميلتون قطن فوطة | — | — | — | — | 310 |

The source labels shrinkage as length/width. Preserve the two values separately; do not normalize units or reinterpret the measurements without owner confirmation. Fabric width and ounces are specifications, not stock quantities.

### Zipper catalog (prices in EGP; pricing unit not specified in source)

| Size | Reference price EGP |
|---:|---:|
| 8 | 3 |
| 10 | 3.5 |
| 12 | 4 |
| 14 | 4.5 |
| 16 | 4.75 |

### Product model requirements

- Support product families/categories (fabric, zipper, and future categories) and configurable attributes/specifications.
- Fabric attributes: width, ounces/weight, length shrinkage, width shrinkage, fabric subtype/name.
- Zipper attributes: size.
- Keep purchase cost, sale price, and dated price lists distinct; store currency and pricing unit explicitly. The supplied price figures are reference prices only until their unit/basis and effective dates are confirmed.
- Product master creation/import must not imply an on-hand quantity. Existing products.current_stock has a database default of 0; do not treat that default as a verified physical zero. Implement an explicit inventory initialization/verification state before any availability, deduction, reservation, or COGS calculation is enabled.
- Do not insert fabricated product stock, opening balances, or stock movements from these images. Actual inventory quantities and valuation remain deferred to the owner's physical stocktake and approval.



### Color and product-family requirements confirmed by owner

- Add an optional color field beside the product name on every invoice line. The field must allow choosing a suggested color or typing a new color without a code deployment.
- Seed suggested colors: أسود، شانيه، أبيض، أوف وايت، بني، برجندي، نبيتي، أحمر، بيج، روز، زيتى، زيتى غ، أخضر، بطيخى، فوشيا. Include كحلي as a suggested color for fabric variants based on the owner's example.
- Fabric variants (including صيني T1, أمريكي, and هندي) must support multiple colors under the same base product. ميلتون supports the supplied color list. Add ريب as a fabric/product family with the same supplied colors as ميلتون.
- Product names and colors remain separately stored; adding a new name or color must be possible from the workflow. Invoice line color is optional and must appear in invoice details and printed/PDF invoices.
- Do not assume every color applies to every fabric; the owner can choose or enter the actual color per line.



### Confirmed units of measure from owner

- Fabric items in the supplied catalog: meter (متر).
- Zippers: piece (قطعة).
- The product and invoice model must support additional units, including kilogram (كيلو), for future product families.
- Unit of measure must be stored per product/SKU variant and preselected automatically on invoice lines, while remaining editable only where the user's permissions and product rules allow.
- Never assume all future items use meters or pieces; keep the unit catalog extensible and preserve conversion factors only when explicitly configured.



### Unit-of-measure correction confirmed by owner

The unit assignments for the supplied catalog are:
- Fabric sold by meter: أمريكي ثابت، أمريكي ليكرا، صيني T1، هندي ثابت، هندي ليكرا، هندي كازين.
- ميلتون (all listed variants/colors): kilogram (كيلو).
- ريب (all colors shared with ميلتون): kilogram (كيلو).
- Zippers (all sizes): piece (قطعة).
- Future product families may use kilogram, meter, piece, roll, or other configured units.


## Owner-confirmed financial and operational rules (2026-12-15)

### Invoice review and posting workflow
- Warehouse operator creates and submits sales, purchase, and return invoices; submitted invoices remain pending review.
- Either the accountant OR system administrator may review and approve/reject/return an invoice. One approver is sufficient; dual approval is not required.
- Only an approved invoice posts to the customer/supplier subledger and accounting journals. Before approval it must not change party balances or financial statements.
- Returned invoices go back to the creator with a reason and can be resubmitted.
- Once approved, an invoice cannot be directly edited or deleted. Correct it through a documented cancellation/reversal or debit/credit note, preserving the original document and audit history.
- Alerts are required for pending invoice reviews, cheque due dates, overdue customer/supplier balances, and monthly warehouse rent.

### Roles and permissions
- System administrator: full system configuration and access.
- Accountant: all accounting, customer/supplier balances, treasury, cashbox, banks, wallets, cheques, expenses, payroll/worker financials, financial reports, invoice review and approval.
- Warehouse operator: commercial invoices (sales, purchases, returns) and invoice-related operational work only; no cashbox, payment, cheque, bank/wallet, expense or accounting administration permissions.
- Accountant or system administrator can approve an invoice independently. Warehouse users cannot approve their own invoices.
- No mandatory approval workflow for ordinary expense/payment entry: authorized accountant/system administrator users can record it directly.
- Audit log records actor, timestamp, action, document reference, and before/after values for edits, cancellations, approvals and financial transactions. Financial history must not be erased by hard deletion.
- Do NOT implement daily accounting close/lock. Daily reports remain editable through authorized corrections and audit history.

### Customer/supplier settlement and treasury
- One cashbox only. Each bank account and each electronic wallet is represented as its own financial account.
- Customers and suppliers may settle by cash, electronic wallet, bank transfer, post-dated cheque, credit/term settlement, or multiple partial payments.
- A single invoice may receive multiple instalments on different dates and with different payment methods. The system calculates paid and remaining balances.
- A payment-on-account may be recorded without invoice allocation; it reduces the party's balance/creates an available credit and can be allocated to invoices later.
- Workers are paid in cash.
- Internal transfers between cashbox, banks and wallets are transfers, not income or expense.
- Cheques have an auditable lifecycle: received/issued, held or endorsed/transferred, due, cleared/paid, bounced, or cancelled. A post-dated cheque is not cash before clearance.
- Received customer cheques may be handed over unchanged to a supplier either against an existing payable OR as an advance for future supplies, even if no payable exists at handover time. Track the original cheque number, bank, drawer, amount and due date, and its custody/endorsement chain. Do not record the cheque as cash received into the cashbox and then as a cash payment.
- When a customer cheque is transferred to a supplier for future supplies, record its full amount as an advance/credit in our favour with that supplier. Supplier deliveries may arrive once or in multiple batches and are applied against the advance. The remaining supplier advance is visible in the supplier statement. Any returned cheque or cash/bank refund is recorded as a settlement against the advance; cheque bounce must trigger review/reversal of the related customer and supplier balances.
- A supplier account is a single unified account (no separate branch accounts). Do not enforce customer/supplier credit limits.
- Monthly rent is a recurring monthly obligation/reminder. Electricity is recorded as prepaid/consumption-based top-ups, not assumed as a fixed monthly bill.

### Pricing and profitability
- One default sale price per product, automatically suggested on invoice lines.
- Warehouse operator may override the suggested price on an individual invoice line. The override changes only that invoice line, not the product's default price.
- Preserve suggested/default price, actual invoice price, actor and timestamp for price overrides. Accountant/system administrator manage default product prices and review price variance reports.
- Calculate margin/profit only when reliable purchase cost is available and inventory has been physically counted, reconciled and activated. Until then show profitability as unavailable/unverified, not as zero or an estimate.

### Reporting
- Detailed customer and supplier statements show every invoice, return, receipt/payment, cheque movement, advance, allocation and adjustment, with running balance after each transaction.
- Financial position report shows total customer receivables, supplier payables, supplier advances, cheque exposure (received/issued/endorsed), and net position.
- Debt aging report for both customers and suppliers: not yet due, 1–30, 31–60, 61–90, and over 90 days.
- Daily activity report: sales, returns, purchases, collections, supplier payments, expenses, cashbox/bank/wallet movements and net daily movement. Allow arbitrary historical dates and date ranges.
- No daily accounting lock/close process.

### Expense handling
- External/operating expenses include warehouse rent, electricity top-ups by consumption, goods transport, maintenance, utilities, meals and other configured categories.
- Every expense records transaction date, amount, category, payment account, description, creator and optional receipt attachment.
- Prevent double-counting staff meals or worker outlays between expense records and payroll deductions.

