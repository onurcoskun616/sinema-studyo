-- Araştırma dosyaları tablosu (kaynak ajanları → hakem → senarist → tarih editörü).
-- Supabase → SQL Editor'da bir kez çalıştırın. Mevcut sv_* tablolarına dokunmaz.
-- Erişim kuralları (RLS politikaları ve yetkiler) sv_tasks tablosundan aynen kopyalanır,
-- böylece bu tablo da yalnızca x-sv-secret başlığını taşıyan isteklere açık olur.

create table if not exists public.sv_research (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  period text not null,
  scope text default '',
  seed text default '',
  notes text default '',
  narrator text default 'Cebertî',
  duration int default 25,
  agents jsonb default '[]'::jsonb,
  stage text default 'research',
  status text default 'working',
  progress jsonb,
  error text,
  reports jsonb,
  cards jsonb,
  dropped jsonb,
  gaps jsonb,
  summary text,
  script jsonb,
  review jsonb,
  projects jsonb,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

alter table public.sv_research enable row level security;

do $$
declare r record;
begin
  for r in select * from pg_policies where schemaname = 'public' and tablename = 'sv_tasks' loop
    execute format('drop policy if exists %I on public.sv_research', r.policyname);
    execute format('create policy %I on public.sv_research as %s for %s to %s %s %s',
      r.policyname, r.permissive, r.cmd,
      (select string_agg(case when x = 'public' then 'public' else quote_ident(x) end, ', ') from unnest(r.roles) x),
      case when r.qual is not null then 'using (' || r.qual || ')' else '' end,
      case when r.with_check is not null then 'with check (' || r.with_check || ')' else '' end);
  end loop;
  for r in select grantee, privilege_type from information_schema.role_table_grants
           where table_schema = 'public' and table_name = 'sv_tasks' and grantee in ('anon', 'authenticated') loop
    execute format('grant %s on public.sv_research to %I', r.privilege_type, r.grantee);
  end loop;
end $$;

-- Kontrol: aşağıdaki sorgu sv_tasks ile aynı politikaları listelemeli.
select tablename, policyname, cmd from pg_policies where tablename in ('sv_tasks', 'sv_research') order by tablename;
