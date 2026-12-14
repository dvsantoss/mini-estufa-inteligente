-- Schema do Supabase da miniestufa. Rodar no SQL Editor; pode ser executado mais de uma vez.
-- Atualize este arquivo sempre que uma mudança mexer no banco.

create table if not exists leituras (
  id bigint generated always as identity primary key,
  created_at timestamptz default now(),
  temperatura real,
  "umidadeAr" real,
  "umidadeSolo" int,
  luminosidade int,
  bomba boolean,
  cooler boolean,
  janela text,
  modo text,
  seguranca boolean
);

create table if not exists comandos (
  id bigint generated always as identity primary key,
  created_at timestamptz default now(),
  comando text not null,
  executado boolean default false
);

-- segurança: só o necessário para o ESP e o app
alter table leituras enable row level security;
alter table comandos enable row level security;

drop policy if exists "insere leituras" on leituras;
create policy "insere leituras" on leituras for insert to anon with check (true);
drop policy if exists "le leituras" on leituras;
create policy "le leituras" on leituras for select to anon using (true);
drop policy if exists "insere comandos" on comandos;
create policy "insere comandos" on comandos for insert to anon with check (true);
drop policy if exists "le comandos" on comandos;
create policy "le comandos" on comandos for select to anon using (true);
drop policy if exists "atualiza comandos" on comandos;
create policy "atualiza comandos" on comandos for update to anon using (true) with check (true);

-- tempo real para o app (o if evita erro ao rodar de novo)
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'leituras'
  ) then
    alter publication supabase_realtime add table leituras;
  end if;
end $$;
