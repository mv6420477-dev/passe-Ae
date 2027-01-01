-- Passea Aê | Execute no SQL Editor do Supabase.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  phone text,
  role text not null default 'tutor' check (role in ('tutor','walker','admin')),
  bio text,
  neighborhoods text[] not null default '{}',
  walker_approved boolean not null default false,
  created_at timestamptz not null default now()
);
create table if not exists public.dogs (
  id uuid primary key default gen_random_uuid(),
  tutor_id uuid not null references public.profiles(id) on delete cascade,
  name text not null,
  breed text,
  age integer check (age is null or age between 0 and 40),
  notes text,
  created_at timestamptz not null default now()
);
create table if not exists public.bookings (
  id uuid primary key default gen_random_uuid(),
  tutor_id uuid not null references public.profiles(id),
  walker_id uuid not null references public.profiles(id),
  dog_id uuid not null references public.dogs(id),
  scheduled_at timestamptz not null,
  duration_minutes integer not null check (duration_minutes in (30,60)),
  price_cents integer not null check (price_cents > 0),
  status text not null default 'pending' check (status in ('pending','accepted','declined','cancelled','completed')),
  created_at timestamptz not null default now(),
  constraint booking_different_users check (tutor_id <> walker_id)
);
create index if not exists bookings_tutor_idx on public.bookings(tutor_id,created_at desc);
create index if not exists bookings_walker_idx on public.bookings(walker_id,created_at desc);

-- Cria automaticamente o perfil quando uma conta é registrada.
create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
declare requested_role text;
begin
  requested_role := coalesce(new.raw_user_meta_data->>'role','tutor');
  if requested_role not in ('tutor','walker') then requested_role := 'tutor'; end if;
  insert into public.profiles(id,full_name,phone,role)
  values(new.id,coalesce(new.raw_user_meta_data->>'full_name',''),new.raw_user_meta_data->>'phone',requested_role)
  on conflict(id) do nothing;
  return new;
end; $$;
drop trigger if exists on_auth_user_created_passeaae on auth.users;
create trigger on_auth_user_created_passeaae after insert on auth.users for each row execute procedure public.handle_new_user();


-- Função SECURITY DEFINER evita recursão nas políticas que precisam verificar admin.
create or replace function public.is_admin() returns boolean language sql stable security definer set search_path=public as $$
  select exists(select 1 from public.profiles where id=auth.uid() and role='admin');
$$;

-- Impede que o próprio usuário se promova a admin ou aprove o próprio perfil.
create or replace function public.protect_profile_privileges() returns trigger language plpgsql as $$
begin
  if auth.uid() is not null and not public.is_admin() then
    new.role := old.role;
    new.walker_approved := old.walker_approved;
  end if;
  return new;
end; $$;
drop trigger if exists protect_profile_privileges_trigger on public.profiles;
create trigger protect_profile_privileges_trigger before update on public.profiles for each row execute function public.protect_profile_privileges();

alter table public.profiles enable row level security;
alter table public.dogs enable row level security;
alter table public.bookings enable row level security;

-- Profiles: usuário vê o próprio perfil; tutores podem ver passeadores aprovados; admin vê todos.
drop policy if exists "profiles_read" on public.profiles;
create policy "profiles_read" on public.profiles for select to authenticated using (
  id = auth.uid() or (role='walker' and walker_approved=true) or public.is_admin()
);
drop policy if exists "profiles_insert_self" on public.profiles;
create policy "profiles_insert_self" on public.profiles for insert to authenticated with check (id=auth.uid() and role in ('tutor','walker') and walker_approved=false);
drop policy if exists "profiles_update_self_or_admin" on public.profiles;
create policy "profiles_update_self_or_admin" on public.profiles for update to authenticated using (id=auth.uid() or public.is_admin()) with check (id=auth.uid() or public.is_admin());

-- Dogs: apenas o tutor dono ou administrador pode acessar.
drop policy if exists "dogs_select_owner_admin" on public.dogs;
create policy "dogs_select_owner_admin" on public.dogs for select to authenticated using (tutor_id=auth.uid() or public.is_admin());
drop policy if exists "dogs_insert_owner" on public.dogs;
create policy "dogs_insert_owner" on public.dogs for insert to authenticated with check (tutor_id=auth.uid() and exists(select 1 from public.profiles me where me.id=auth.uid() and me.role='tutor'));
drop policy if exists "dogs_update_owner_admin" on public.dogs;
create policy "dogs_update_owner_admin" on public.dogs for update to authenticated using (tutor_id=auth.uid() or public.is_admin()) with check (tutor_id=auth.uid() or public.is_admin());
drop policy if exists "dogs_delete_owner_admin" on public.dogs;
create policy "dogs_delete_owner_admin" on public.dogs for delete to authenticated using (tutor_id=auth.uid() or public.is_admin());

-- Bookings: tutor cria e acompanha; passeador vê seus pedidos e pode alterar o status; admin gerencia tudo.
drop policy if exists "bookings_select_participants_admin" on public.bookings;
create policy "bookings_select_participants_admin" on public.bookings for select to authenticated using (tutor_id=auth.uid() or walker_id=auth.uid() or public.is_admin());
drop policy if exists "bookings_insert_tutor" on public.bookings;
create policy "bookings_insert_tutor" on public.bookings for insert to authenticated with check (
  tutor_id=auth.uid() and status='pending' and exists(select 1 from public.profiles t where t.id=auth.uid() and t.role='tutor')
  and exists(select 1 from public.profiles w where w.id=walker_id and w.role='walker' and w.walker_approved=true)
  and exists(select 1 from public.dogs d where d.id=dog_id and d.tutor_id=auth.uid())
);
drop policy if exists "bookings_update_walker_admin" on public.bookings;
create policy "bookings_update_walker_admin" on public.bookings for update to authenticated using (
  walker_id=auth.uid() or public.is_admin()
) with check (
  walker_id=auth.uid() or public.is_admin()
);
drop policy if exists "bookings_cancel_tutor" on public.bookings;
create policy "bookings_cancel_tutor" on public.bookings for update to authenticated using (tutor_id=auth.uid()) with check (tutor_id=auth.uid() and status='cancelled');

-- ATENÇÃO: depois de criar sua conta, promova manualmente seu usuário a admin:
-- select id,email from auth.users;
-- update public.profiles set role='admin' where id='COLE-AQUI-O-UUID-DO-SEU-USUARIO';
