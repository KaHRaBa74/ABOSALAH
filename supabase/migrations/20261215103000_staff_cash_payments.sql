alter table public.staff_payroll_entries add column if not exists financial_transaction_id uuid references public.financial_transactions(id);
alter table public.staff_payroll_entries drop constraint if exists staff_payroll_entries_entry_type_check;
alter table public.staff_payroll_entries add constraint staff_payroll_entries_entry_type_check check (entry_type = any (array['bonus','deduction','advance','daily_withdrawal','payment']::text[]));
alter table public.staff_payroll_entries drop constraint if exists staff_payroll_payment_requires_transaction;
alter table public.staff_payroll_entries add constraint staff_payroll_payment_requires_transaction check (entry_type <> 'payment' or financial_transaction_id is not null);
create or replace function public.pay_staff_member(p_staff_id uuid,p_account_id uuid,p_payment_date date,p_amount numeric,p_notes text default null)
returns uuid language plpgsql security definer set search_path=public as $$
declare v_staff public.staff_members; v_account public.financial_accounts; v_tx uuid; v_entry uuid;
begin
 if auth.uid() is null or public.current_role() not in ('admin','accountant') then raise exception 'غير مصرح بصرف مستحقات العمال'; end if;
 if p_amount is null or p_amount<=0 then raise exception 'قيمة الصرف يجب أن تكون أكبر من صفر'; end if;
 select * into v_staff from public.staff_members where id=p_staff_id and is_active=true;
 if v_staff.id is null then raise exception 'العامل غير موجود أو غير نشط'; end if;
 select * into v_account from public.financial_accounts where id=p_account_id and is_active=true and account_type='cashbox';
 if v_account.id is null then raise exception 'صرف العمال يتم من الخزنة النقدية فقط'; end if;
 insert into public.financial_transactions(account_id,transaction_date,direction,category,amount,payment_method,notes,status,created_by)
 values(v_account.id,coalesce(p_payment_date,current_date),'out','صرف مستحقات عامل: '||v_staff.name,p_amount,'cash',p_notes,'posted',auth.uid()) returning id into v_tx;
 insert into public.staff_payroll_entries(staff_id,entry_date,entry_type,amount,notes,created_by,financial_transaction_id)
 values(v_staff.id,coalesce(p_payment_date,current_date),'payment',p_amount,p_notes,auth.uid(),v_tx) returning id into v_entry;
 return v_entry;
end; $$;
revoke all on function public.pay_staff_member(uuid,uuid,date,numeric,text) from public,anon;
grant execute on function public.pay_staff_member(uuid,uuid,date,numeric,text) to authenticated;