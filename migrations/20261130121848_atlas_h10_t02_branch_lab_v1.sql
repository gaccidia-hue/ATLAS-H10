INSERT INTO harness_lab_v1.agents(agent_id,version,input_value,factors,task_contract) VALUES
('ATLAS-T02-A',1,24,ARRAY[1,1,1],'{"task":"LAB_ONLY","protocol":"H10-T02","case":"R01","production_actions":false}'::jsonb),
('ATLAS-T02-B',1,17,ARRAY[1,1,1],'{"task":"LAB_ONLY","protocol":"H10-T02","case":"R02","production_actions":false}'::jsonb);
CREATE FUNCTION harness_lab_v1.atlas_t02_next() RETURNS jsonb
LANGUAGE plpgsql SECURITY INVOKER SET search_path TO '' AS $fn$
DECLARE a harness_lab_v1.agents%ROWTYPE; r harness_lab_v1.runs%ROWTYPE; req text; b text; v integer;
BEGIN
 PERFORM pg_catalog.pg_advisory_xact_lock(3011270201::bigint);
 SELECT ag.* INTO a FROM harness_lab_v1.agents ag
 WHERE ag.agent_id IN ('ATLAS-T02-A','ATLAS-T02-B')
 AND NOT EXISTS (SELECT 1 FROM harness_lab_v1.runs rr WHERE rr.request_id=CASE ag.agent_id WHEN 'ATLAS-T02-A' THEN 'LAB-ATLAS-H10-T02-R01' ELSE 'LAB-ATLAS-H10-T02-R02' END)
 ORDER BY ag.agent_id LIMIT 1;
 IF NOT FOUND THEN RETURN pg_catalog.jsonb_build_object('status','NO_ELIGIBLE_ROW'); END IF;
 req:=CASE a.agent_id WHEN 'ATLAS-T02-A' THEN 'LAB-ATLAS-H10-T02-R01' ELSE 'LAB-ATLAS-H10-T02-R02' END;
 IF a.input_value>=20 THEN b:='BRANCH_A'; v:=a.input_value*2;
 ELSE b:='BRANCH_B'; v:=a.input_value+5; END IF;
 INSERT INTO harness_lab_v1.runs(request_id,agent_id,workflow_version,caller_role,trace,outcome,task_contract)
 VALUES(req,a.agent_id,a.version,current_user,pg_catalog.jsonb_build_array(pg_catalog.jsonb_build_object('step',0,'state','READY','value',a.input_value),pg_catalog.jsonb_build_object('step',1,'state','DONE','value',v,'branch',b,'condition',a.input_value>=20)),'PASS',a.task_contract)
 RETURNING * INTO r;
 RETURN pg_catalog.to_jsonb(r);
END;
$fn$;
REVOKE ALL ON FUNCTION harness_lab_v1.atlas_t02_next() FROM PUBLIC, anon, authenticated, service_role;