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

alter table leituras add column if not exists "anguloJanela" int;
alter table leituras add column if not exists "irrigacaoRapida" boolean;
alter table leituras add column if not exists "ventilacaoMaxima" boolean;
alter table leituras add column if not exists "modoEconomico" boolean;
alter table leituras add column if not exists alerta text; -- falha de sensor, ex.: 'falha_dht'; null = sem alerta

create table if not exists comandos (
  id bigint generated always as identity primary key,
  created_at timestamptz default now(),
  comando text not null,
  executado boolean default false
);

-- limites da automação: uma linha só (id = 1), o app edita e o ESP lê
-- as faixas batem com a validação do firmware (lerConfig)
create table if not exists config (
  id int primary key default 1 check (id = 1),
  "limiteUmidadeSoloMin" int not null default 35 check ("limiteUmidadeSoloMin" between 10 and 70),
  "limiteTemperaturaMax" real not null default 28 check ("limiteTemperaturaMax" between 15 and 40),
  perfil text not null default 'Personalizado'
);

insert into config (id) values (1) on conflict (id) do nothing;

-- acesso às tabelas; o RLS abaixo filtra as linhas
-- anon = ESP32 e simulador (só a chave pública); authenticated = app com usuário logado
-- revoga tudo antes para limpar grants antigos e os que o Supabase concede por padrão
revoke all on leituras, comandos, config from anon, authenticated;

grant insert on leituras to anon;
grant select on comandos to anon;
grant update (executado) on comandos to anon; -- a placa só marca o comando como executado
grant select on config to anon;

grant select on leituras to authenticated;
grant select, insert on comandos to authenticated;
grant select, update on config to authenticated;

-- segurança: só o necessário para o ESP e o app
alter table leituras enable row level security;
alter table comandos enable row level security;
alter table config enable row level security;

-- ESP32 / simulador
drop policy if exists "insere leituras" on leituras;
create policy "insere leituras" on leituras for insert to anon with check (true);
drop policy if exists "le comandos" on comandos;
create policy "le comandos" on comandos for select to anon using (true);
drop policy if exists "atualiza comandos" on comandos;
create policy "atualiza comandos" on comandos for update to anon using (true) with check (true);
drop policy if exists "le config" on config;
create policy "le config" on config for select to anon using (true);

-- app (usuário logado)
drop policy if exists "le leituras" on leituras;
create policy "le leituras" on leituras for select to authenticated using (true);
drop policy if exists "insere comandos" on comandos;
create policy "insere comandos" on comandos for insert to authenticated with check (true);
drop policy if exists "app le comandos" on comandos;
create policy "app le comandos" on comandos for select to authenticated using (true);
-- config: sem insert/delete, a única linha já existe
drop policy if exists "app le config" on config;
create policy "app le config" on config for select to authenticated using (true);
drop policy if exists "atualiza config" on config;
create policy "atualiza config" on config for update to authenticated using (true) with check (true);

-- tempo real para o app (o if evita erro ao rodar de novo)
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'leituras'
  ) then
    alter publication supabase_realtime add table leituras;
  end if;
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'comandos'
  ) then
    alter publication supabase_realtime add table comandos;
  end if;
end $$;
