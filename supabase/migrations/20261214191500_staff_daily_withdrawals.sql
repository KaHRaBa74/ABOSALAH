alter table public.staff_payroll_entries
 drop constraint if exists staff_payroll_entries_entry_type_check;

alter table public.staff_payroll_entries
 add constraint staff_payroll_entries_entry_type_check
 check (entry_type in ('bonus', 'deduction', 'advance', 'daily_withdrawal'));
