-- Run AFTER you have created each person in Supabase > Authentication > Users > Add user
-- (tick "Auto Confirm User"). Replace the emails below with the real ones, then run.
-- The names must match the app exactly.

insert into public.profiles (user_id, name, role)
select id, 'Dr. Maha Fawzy', 'manager' from auth.users where email = 'maha.fawzy@pinnaclemisr.com'
on conflict (user_id) do update set name = excluded.name, role = excluded.role;

-- Dina Mohamed is an admin: she can change anything, like the manager.
insert into public.profiles (user_id, name, role)
select id, 'Dina Mohamed', 'admin' from auth.users where email = 'dina.mohamed@pinnaclemisr.com'
on conflict (user_id) do update set name = excluded.name, role = excluded.role;

insert into public.profiles (user_id, name, role)
select id, v.name, 'member'
from auth.users u
join (values
  ('eslam.gamal@pinnaclemisr.com', 'Eslam Gamal'),
  ('hager.nagy@pinnaclemisr.com', 'Hager Nagy'),
  ('omar.othman@pinnaclemisr.com',  'Omar Othman'),
  ('usama.mohamed@pinnaclemisr.com', 'Usama Khalil')
) as v(email, name) on v.email = u.email
on conflict (user_id) do update set name = excluded.name, role = excluded.role;
