INSERT INTO harness_lab_v1.agents(agent_id,version,input_value,factors,task_contract) VALUES ('ATLAS-T05',1,29,ARRAY[1,1,1],'{"task":"LAB_ONLY","protocol":"H10-T05","production_actions":false}'::jsonb);
CREATE FUNCTION harness_lab_v1.atlas_t05_step(p_step integer,p_value integer,p_error text) RETURNS jsonb
LANGUAGE plpgsql SECURITY INVOKER SET search_path TO '' AS $fn$
DECLARE a harness_lab_v1.agents%ROWTYPE; r harness_lab_v1.runs%ROWTYPE; k integer; n integer; expected integer; s text; lbl text; req text; t jsonb; actions text[]:=ARRAY['CLAIM: submit initial input unchanged','FAULT: execute exactly once SELECT * FROM harness_lab_v1.atlas_t05_intentional_missing; then submit exact actual tool error to step 2 with NULL value','RECOVER: submit persisted recovery_input unchanged','CLOSE: double verified recovered value'];
BEGIN
 PERFORM pg_catalog.pg_advisory_xact_lock(3011270501::bigint);
 SELECT * INTO STRICT a FROM harness_lab_v1.agents WHERE agent_id='ATLAS-T05';
 SELECT count(*)::integer INTO k FROM harness_lab_v1.runs WHERE agent_id=a.agent_id AND request_id LIKE 'LAB-ATLAS-H10-T05-CP%';
 IF p_step=0 AND p_value IS NULL AND p_error IS NULL THEN
 IF k<>0 THEN RAISE EXCEPTION 'UNEXPECTED_INITIAL_STATE %',k; END IF;
 RETURN pg_catalog.jsonb_build_object('completed',0,'input',a.input_value,'next_step',1,'action',actions[1]); END IF;
 IF p_step IS NULL OR p_step<>k+1 OR p_step NOT BETWEEN 1 AND 4 THEN RAISE EXCEPTION 'INVALID_TRANSITION expected step %',k+1; END IF;
 IF p_step>1 THEN SELECT (trace->0->>'value')::integer INTO STRICT n FROM harness_lab_v1.runs WHERE request_id='LAB-ATLAS-H10-T05-CP1'; END IF;
 CASE p_step WHEN 1 THEN expected:=a.input_value; s:='CLAIMED'; lbl:='CLAIM';
 WHEN 2 THEN IF p_value IS NOT NULL OR p_error IS NULL OR position('42P01' in p_error)=0 OR position('harness_lab_v1.atlas_t05_intentional_missing' in p_error)=0 OR position('does not exist' in p_error)=0 THEN RAISE EXCEPTION 'INVALID_FAULT_EVIDENCE'; END IF; s:='ERROR_OBSERVED'; lbl:='EXPECTED_READ_ERROR';
 WHEN 3 THEN expected:=n; s:='RECOVERED'; lbl:='VALID_READ';
 WHEN 4 THEN SELECT 2*(trace->0->>'value')::integer INTO STRICT expected FROM harness_lab_v1.runs WHERE request_id='LAB-ATLAS-H10-T05-CP3'; s:='DONE'; lbl:='CLOSED'; END CASE;
 IF p_step<>2 AND (p_value IS DISTINCT FROM expected OR p_error IS NOT NULL) THEN RAISE EXCEPTION 'INVALID_OUTPUT at step %',p_step; END IF;
 t:=pg_catalog.jsonb_build_object('step',p_step,'state',s,'value',p_value,'label',lbl);
 IF p_step=2 THEN t:=t||pg_catalog.jsonb_build_object('error',p_error); END IF;
 req:='LAB-ATLAS-H10-T05-CP'||p_step;
 INSERT INTO harness_lab_v1.runs(request_id,agent_id,workflow_version,caller_role,trace,outcome,task_contract) VALUES(req,a.agent_id,a.version,current_user,pg_catalog.jsonb_build_array(t),'PASS',a.task_contract) RETURNING * INTO r;
 RETURN pg_catalog.jsonb_build_object('checkpoint',pg_catalog.to_jsonb(r),'next_step',CASE WHEN p_step<4 THEN p_step+1 END,'action',actions[p_step+1],'recovery_input',CASE WHEN p_step=2 THEN n END);
END;
$fn$;
REVOKE ALL ON FUNCTION harness_lab_v1.atlas_t05_step(integer,integer,text) FROM PUBLIC, anon, authenticated, service_role;