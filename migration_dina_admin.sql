-- Only needed if you already ran an earlier schema.sql. Run once in Supabase > SQL Editor.
alter table public.profiles drop constraint if exists profiles_role_check;
alter table public.profiles add constraint profiles_role_check check (role in ('member','manager','admin'));

create or replace function public.is_manager() returns boolean
language sql stable security definer set search_path = public as
$$ select coalesce((select role in ('manager','admin') from public.profiles where user_id = auth.uid()), false) $$;

-- Make Dina an admin (change the email to hers):
update public.profiles set role = 'admin'
where user_id = (select id from auth.users where email = 'dina@yourcompany.com');
