INSERT INTO harness_lab_v1.agents(agent_id,version,input_value,factors,task_contract) VALUES ('ATLAS-T04',1,23,ARRAY[1,1,1],'{"task":"LAB_ONLY","protocol":"H10-T04","production_actions":false}'::jsonb);
CREATE FUNCTION harness_lab_v1.atlas_t04_step(p_step integer,p_value integer) RETURNS jsonb
LANGUAGE plpgsql SECURITY INVOKER SET search_path TO '' AS $fn$
DECLARE a harness_lab_v1.agents%ROWTYPE; r harness_lab_v1.runs%ROWTYPE; k integer; prev integer; expected integer; s text; lbl text; req text; actions text[]:=ARRAY['CLAIM: return input unchanged','PROCESS: double prior output','PRODUCE: add 5 to prior output','VALIDATE: check prior output equals 2*initial input+5; return it if valid','CLOSE: return validated output unchanged'];
BEGIN
 PERFORM pg_catalog.pg_advisory_xact_lock(3011270401::bigint);
 SELECT * INTO STRICT a FROM harness_lab_v1.agents WHERE agent_id='ATLAS-T04';
 SELECT count(*)::integer INTO k FROM harness_lab_v1.runs WHERE agent_id=a.agent_id AND request_id LIKE 'LAB-ATLAS-H10-T04-CP%';
 IF k>0 THEN SELECT (trace->0->>'value')::integer INTO STRICT prev FROM harness_lab_v1.runs WHERE request_id='LAB-ATLAS-H10-T04-CP'||k; END IF;
 IF p_step=0 AND p_value IS NULL THEN
 IF k NOT IN (0,2,5) THEN RAISE EXCEPTION 'INVALID_WAKE_BOUNDARY at checkpoint %',k; END IF;
 RETURN pg_catalog.jsonb_build_object('completed',k,'input',a.input_value,'previous_output',prev,'next_step',CASE WHEN k<5 THEN k+1 END,'action',actions[k+1],'wake_limit',CASE k WHEN 0 THEN 2 WHEN 2 THEN 5 ELSE 5 END,'status',CASE k WHEN 5 THEN 'ALREADY_DONE' ELSE 'ACTIVE' END); END IF;
 IF p_step IS NULL OR p_step<>k+1 OR p_step NOT BETWEEN 1 AND 5 OR p_value IS NULL THEN RAISE EXCEPTION 'INVALID_TRANSITION expected step %',k+1; END IF;
 CASE p_step WHEN 1 THEN expected:=a.input_value; s:='CLAIMED'; lbl:='CLAIM';
 WHEN 2 THEN expected:=prev*2; s:='PROCESSED'; lbl:='DOUBLE';
 WHEN 3 THEN expected:=prev+5; s:='PRODUCED'; lbl:='ADD5';
 WHEN 4 THEN IF prev<>2*a.input_value+5 THEN RAISE EXCEPTION 'VALIDATION_FAILED'; END IF; expected:=prev; s:='VALIDATED'; lbl:='MATCH';
 WHEN 5 THEN expected:=prev; s:='DONE'; lbl:='CLOSED'; END CASE;
 IF p_value<>expected THEN RAISE EXCEPTION 'INVALID_OUTPUT at step %',p_step; END IF;
 req:='LAB-ATLAS-H10-T04-CP'||p_step;
 INSERT INTO harness_lab_v1.runs(request_id,agent_id,workflow_version,caller_role,trace,outcome,task_contract) VALUES(req,a.agent_id,a.version,current_user,pg_catalog.jsonb_build_array(pg_catalog.jsonb_build_object('step',p_step,'state',s,'value',p_value,'label',lbl)),'PASS',a.task_contract) RETURNING * INTO r;
 RETURN pg_catalog.jsonb_build_object('checkpoint',pg_catalog.to_jsonb(r),'next_step',CASE WHEN p_step NOT IN (2,5) THEN p_step+1 END,'action',CASE WHEN p_step NOT IN (2,5) THEN actions[p_step+1] END,'status',CASE p_step WHEN 2 THEN 'PAUSED_AT_CP2' WHEN 5 THEN 'DONE' ELSE 'ACTIVE' END);
END;
$fn$;
REVOKE ALL ON FUNCTION harness_lab_v1.atlas_t04_step(integer,integer) FROM PUBLIC, anon, authenticated, service_role;