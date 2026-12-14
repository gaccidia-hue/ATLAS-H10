create schema harness_lab_v1;
revoke all on schema harness_lab_v1 from public, anon, authenticated, service_role;
create table harness_lab_v1.agents (
 agent_id text primary key, version integer not null check(version>0), input_value integer not null, factors integer[] not null check(cardinality(factors)=3), task_contract jsonb not null
);
create table harness_lab_v1.runs (
 request_id text primary key, agent_id text not null references harness_lab_v1.agents(agent_id), workflow_version integer not null, receipt uuid not null unique default gen_random_uuid(), executed_at timestamptz not null default clock_timestamp(), caller_role text not null, trace jsonb not null, outcome text not null check(outcome in ('PASS','FAIL')), task_contract jsonb not null
);
alter table harness_lab_v1.agents enable row level security;
alter table harness_lab_v1.runs enable row level security;
revoke all on all tables in schema harness_lab_v1 from public, anon, authenticated, service_role;
insert into harness_lab_v1.agents values ('CANARY',1,17,array[2,2,2],'{"task":"LAB_ONLY","action":"return_server_receipt","production_actions":false}'::jsonb);
create function harness_lab_v1.start_run(p_agent_id text,p_request_id text) returns jsonb
language plpgsql security invoker set search_path = '' as $$
declare a harness_lab_v1.agents%rowtype; r harness_lab_v1.runs%rowtype; v integer; i integer; t jsonb; s text; outcome_value text;
begin
 if p_request_id is null or p_request_id !~ '^LAB-[A-Z0-9-]{1,64}$' then raise exception 'Invalid lab request ID'; end if;
 select * into a from harness_lab_v1.agents where agent_id=p_agent_id;
 if not found then raise exception 'Unknown lab agent'; end if;
 select * into r from harness_lab_v1.runs where request_id=p_request_id;
 if found then
  if r.agent_id<>p_agent_id then raise exception 'Request identity conflict'; end if;
  return to_jsonb(r);
 end if;
 v:=a.input_value;
 t:=jsonb_build_array(jsonb_build_object('step',0,'state','READY','value',v));
 for i in 1..cardinality(a.factors) loop
  v:=v*a.factors[i];
  s:=case when i=cardinality(a.factors) then 'DONE' else 'STEP'||i end;
  t:=t||jsonb_build_array(jsonb_build_object('step',i,'state',s,'value',v));
 end loop;
 outcome_value:=case when v=136 and jsonb_array_length(t)=4 then 'PASS' else 'FAIL' end;
 insert into harness_lab_v1.runs(request_id,agent_id,workflow_version,caller_role,trace,outcome,task_contract)
 values(p_request_id,p_agent_id,a.version,current_user,t,outcome_value,a.task_contract)
 on conflict (request_id) do nothing;
 select * into strict r from harness_lab_v1.runs where request_id=p_request_id;
 if r.agent_id<>p_agent_id then raise exception 'Request identity conflict'; end if;
 return to_jsonb(r);
end; $$;
revoke all on function harness_lab_v1.start_run(text,text) from public, anon, authenticated, service_role;