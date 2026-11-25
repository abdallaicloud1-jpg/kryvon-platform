-- KRYVON member workspace: two optional contact channels for account completion
alter table public.profiles
  add column if not exists contact_method_1 text,
  add column if not exists contact_method_2 text;

alter table public.profiles
  drop constraint if exists profiles_contact_method_1_length_check,
  add constraint profiles_contact_method_1_length_check
    check (contact_method_1 is null or char_length(contact_method_1) <= 120),
  drop constraint if exists profiles_contact_method_2_length_check,
  add constraint profiles_contact_method_2_length_check
    check (contact_method_2 is null or char_length(contact_method_2) <= 120);
