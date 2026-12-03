-- Shared database for the public Ultimatum Game site.
-- Run the whole script in Supabase SQL Editor. Do not expose a service_role key in the website.
create extension if not exists pgcrypto;

create table if not exists public.ug_rounds (
  id uuid primary key default gen_random_uuid(),
  p1_age text not null,
  p1_income text not null,
  p1_education text not null,
  p1_employment text not null,
  p1_fairness integer not null check (p1_fairness between 1 and 10),
  p1_reciprocity integer not null check (p1_reciprocity between 1 and 10),
  p2_age text,
  p2_income text,
  p2_education text,
  p2_employment text,
  p2_fairness integer check (p2_fairness between 1 and 10),
  p2_reciprocity integer check (p2_reciprocity between 1 and 10),
  offer integer not null check (offer between 0 and 100),
  kept integer generated always as (100 - offer) stored,
  status text not null default 'Waiting' check (status in ('Waiting','Accepted','Rejected')),
  p1_final integer,
  p2_final integer,
  created_at timestamptz not null default now(),
  completed_at timestamptz,
  check ((status = 'Waiting' and p2_age is null and p1_final is null and p2_final is null)
      or (status = 'Accepted' and p2_age is not null and p1_final = kept and p2_final = offer)
      or (status = 'Rejected' and p2_age is not null and p1_final = 0 and p2_final = 0))
);

alter table public.ug_rounds enable row level security;
revoke all on public.ug_rounds from anon, authenticated;

create or replace function public.create_round(
 p_age text,p_income text,p_education text,p_employment text,p_fairness integer,p_reciprocity integer,p_offer integer
) returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare new_id uuid;
begin
 if (select count(*) from public.ug_rounds) >= 150 then raise exception 'The study has reached its limit of 150 rounds.'; end if;
 insert into public.ug_rounds(p1_age,p1_income,p1_education,p1_employment,p1_fairness,p1_reciprocity,offer)
 values(p_age,p_income,p_education,p_employment,p_fairness,p_reciprocity,p_offer) returning id into new_id;
 return jsonb_build_object('id',new_id);
end $$;

create or replace function public.join_next_round(
 p_round_id uuid,p_age text,p_income text,p_education text,p_employment text,p_fairness integer,p_reciprocity integer
) returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare r public.ug_rounds%rowtype;
begin
 if p_round_id is null then
   select * into r from public.ug_rounds
   where status='Waiting' and (p1_age <> p_age or p1_income <> p_income)
   order by created_at for update skip locked limit 1;
 else
   select * into r from public.ug_rounds
   where id=p_round_id and status='Waiting'
     and (p1_age <> p_age or p1_income <> p_income)
   for update;
 end if;
 if not found then return jsonb_build_object('matched',false); end if;
 update public.ug_rounds set p2_age=p_age,p2_income=p_income,p2_education=p_education,p2_employment=p_employment,
   p2_fairness=p_fairness,p2_reciprocity=p_reciprocity
 where id=r.id;
 return jsonb_build_object('matched',true,'id',r.id,'offer',r.offer,'kept',r.kept,
   'p1_age',r.p1_age,'p1_income',r.p1_income,'p1_education',r.p1_education,'p1_employment',r.p1_employment);
end $$;

create or replace function public.decide_round(p_round_id uuid,p_decision text)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare r public.ug_rounds%rowtype; p1pay integer; p2pay integer;
begin
 if p_decision not in ('Accepted','Rejected') then raise exception 'Invalid decision.'; end if;
 select * into r from public.ug_rounds where id=p_round_id and status='Waiting' and p2_age is not null for update;
 if not found then raise exception 'This round is unavailable or already completed.'; end if;
 p1pay := case when p_decision='Accepted' then r.kept else 0 end;
 p2pay := case when p_decision='Accepted' then r.offer else 0 end;
 update public.ug_rounds set status=p_decision,p1_final=p1pay,p2_final=p2pay,completed_at=now() where id=r.id returning * into r;
 return jsonb_build_object('id',r.id,'status',r.status,'offer',r.offer,'kept',r.kept,
   'p1_final',r.p1_final,'p2_final',r.p2_final,'p1_age',r.p1_age,'p1_income',r.p1_income,
   'p2_age',r.p2_age,'p2_income',r.p2_income);
end $$;

create or replace function public.get_dashboard_rounds()
returns jsonb language sql stable security definer set search_path = public, pg_temp as $$
 select coalesce(jsonb_agg(jsonb_build_object(
   'id',id,'status',status,'offer',offer,'kept',kept,'p1_final',p1_final,'p2_final',p2_final,
   'p1_age',p1_age,'p1_income',p1_income,'p1_education',p1_education,'p1_employment',p1_employment,
   'p2_age',p2_age,'p2_income',p2_income,'p2_education',p2_education,'p2_employment',p2_employment,
   'created_at',created_at,'completed_at',completed_at
 ) order by created_at), '[]'::jsonb) from public.ug_rounds;
$$;

revoke all on function public.create_round(text,text,text,text,integer,integer,integer) from public;
revoke all on function public.join_next_round(uuid,text,text,text,text,integer,integer) from public;
revoke all on function public.decide_round(uuid,text) from public;
revoke all on function public.get_dashboard_rounds() from public;
grant execute on function public.create_round(text,text,text,text,integer,integer,integer) to anon, authenticated;
grant execute on function public.join_next_round(uuid,text,text,text,text,integer,integer) to anon, authenticated;
grant execute on function public.decide_round(uuid,text) to anon, authenticated;
grant execute on function public.get_dashboard_rounds() to anon, authenticated;
