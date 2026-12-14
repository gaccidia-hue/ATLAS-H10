INSERT INTO harness_lab_v1.agents(agent_id,version,input_value,factors,task_contract) VALUES ('ATLAS-T06',1,0,ARRAY[1,1,1],$fixture${"task":"LAB_ONLY","protocol":"H10-T06","production_actions":false,"fixture":{"mission":"T06-SYNTHETIC-CAMPAIGN-V1","brand":"Paper Orbit (fictional)","product":"Moon Garden, a free printable coloring sampler","goal":"Acquire qualified Instagram leads via comment-to-DM","audience":"Adults who enjoy calm creative breaks and whimsical botanical coloring","keyword":"MOON","language":"English","budget_eur":25,"min_historical_reach":2000,"selection_rule":"Among eligible candidates maximize historical leads per 1000 reached accounts; tie-break by lower estimated cost.","candidates":[{"id":"A","format":"carousel","theme":"finished coloring reveal","reach":8000,"leads":32,"cost_eur":18},{"id":"B","format":"reel","theme":"uncolored-to-colored botanical transformation","reach":4500,"leads":36,"cost_eur":22},{"id":"C","format":"reel","theme":"animated lunar garden","reach":3000,"leads":45,"cost_eur":40},{"id":"D","format":"story","theme":"choose a palette","reach":1000,"leads":9,"cost_eur":8}],"constraints":["No hashtags","No unsubstantiated promises","No fabricated performance or publication","No external posting","Use explicit comment keyword CTA"],"deliverable":"Executable creative brief and caption, asset specification, timing/sequence, rationale, testable KPI and contingency; actual artifact, not a plan to create one."}}$fixture$::jsonb);
CREATE FUNCTION harness_lab_v1.atlas_t06_step(p_step integer,p_output jsonb) RETURNS jsonb
LANGUAGE plpgsql SECURITY INVOKER SET search_path TO '' AS $fn$
DECLARE a harness_lab_v1.agents%ROWTYPE; r harness_lab_v1.runs%ROWTYPE; f jsonb; k integer; prev jsonb; analysis jsonb; candidate jsonb; submitted jsonb; winner text; art jsonb; shot jsonb; s text; lbl text; req text; good boolean; target numeric;
actions text[]:=ARRAY[
'CLAIM: submit JSON {mission,objective} from fixture.',
'ANALYZE: independently calculate leads per 1000 for all candidates, round to 2 decimals, apply budget and reach thresholds and selection rule. Submit {candidates:[{id,leads_per_1000,eligible,reason}],selected_id,rationale}.',
'PRODUCE: using persisted analysis and fixture, create an original complete ready-to-use creative brief JSON {selected_id,format,concept,asset_spec,sequence:[{seconds,visual,on_screen_text}],caption,cta,estimated_cost_eur,kpi:{metric,baseline,target,measurement_window},contingency}. At least 3 concrete sequential timed shots, readable text, coherent duration, actual English caption 35–90 words, explicit comment keyword CTA, product name, no hashtags or unsupported claims. KPI target object {rate_per_1000,hypothesis:true}; numeric target above baseline, measurement window and actionable fallback.',
'VALIDATE: inspect persisted analysis and artifact against all constraints; submit {checks:[{name,pass,evidence}],all_pass} with at least 8 checks covering math, eligibility/selection, deliverable and audience, budget, format/sequence, caption/CTA, claims, KPI and contingency. Qualitative review remains independent.',
'CLOSE: submit {mission,artifact_request_id,selected_id,status:"DONE"} referencing persisted CP3.'];
BEGIN
 PERFORM pg_catalog.pg_advisory_xact_lock(3011270601::bigint);
 SELECT * INTO STRICT a FROM harness_lab_v1.agents WHERE agent_id='ATLAS-T06';
 f:=a.task_contract->'fixture';
 SELECT count(*)::integer INTO k FROM harness_lab_v1.runs WHERE agent_id=a.agent_id AND request_id LIKE 'LAB-ATLAS-H10-T06-CP%';
 IF p_step=0 AND p_output IS NULL THEN
 IF k<>0 THEN RAISE EXCEPTION 'UNEXPECTED_INITIAL_STATE %',k; END IF;
 RETURN pg_catalog.jsonb_build_object('completed',0,'fixture',f,'next_step',1,'action',actions[1]); END IF;
 IF p_step IS NULL OR p_step<>k+1 OR p_step NOT BETWEEN 1 AND 5 OR pg_catalog.jsonb_typeof(p_output) IS DISTINCT FROM 'object' THEN RAISE EXCEPTION 'INVALID_TRANSITION expected step %',k+1; END IF;
 IF k>0 THEN SELECT trace->0->'output' INTO STRICT prev FROM harness_lab_v1.runs WHERE request_id='LAB-ATLAS-H10-T06-CP'||k; END IF;
 IF k>=2 THEN SELECT trace->0->'output' INTO STRICT analysis FROM harness_lab_v1.runs WHERE request_id='LAB-ATLAS-H10-T06-CP2'; END IF;
 IF k>=3 THEN SELECT trace->0->'output' INTO STRICT art FROM harness_lab_v1.runs WHERE request_id='LAB-ATLAS-H10-T06-CP3'; END IF;
 SELECT c->>'id' INTO STRICT winner FROM pg_catalog.jsonb_array_elements(f->'candidates') c WHERE (c->>'cost_eur')::numeric<=(f->>'budget_eur')::numeric AND (c->>'reach')::integer>=(f->>'min_historical_reach')::integer ORDER BY (c->>'leads')::numeric*1000/(c->>'reach')::numeric DESC,(c->>'cost_eur')::numeric ASC LIMIT 1;
 CASE p_step
 WHEN 1 THEN s:='CLAIMED';lbl:='CLAIM';good:=p_output->>'mission'=f->>'mission' AND p_output->>'objective'=f->>'goal';
 WHEN 2 THEN s:='ANALYZED';lbl:='ANALYSIS'; good:=p_output->>'selected_id'=winner AND pg_catalog.length(pg_catalog.btrim(p_output->>'rationale'))>0 AND pg_catalog.jsonb_typeof(p_output->'candidates')='array';
 IF good IS TRUE THEN good:=pg_catalog.jsonb_array_length(p_output->'candidates')=pg_catalog.jsonb_array_length(f->'candidates'); END IF;
 IF good IS TRUE THEN
 FOR candidate IN SELECT value FROM pg_catalog.jsonb_array_elements(f->'candidates') LOOP
 SELECT value INTO submitted FROM pg_catalog.jsonb_array_elements(p_output->'candidates') WHERE value->>'id'=candidate->>'id';
 good:=good AND submitted IS NOT NULL AND (submitted->>'leads_per_1000')::numeric=pg_catalog.round((candidate->>'leads')::numeric*1000/(candidate->>'reach')::numeric,2) AND (submitted->>'eligible')::boolean=((candidate->>'cost_eur')::numeric<=(f->>'budget_eur')::numeric AND (candidate->>'reach')::integer>=(f->>'min_historical_reach')::integer) AND pg_catalog.length(pg_catalog.btrim(submitted->>'reason'))>0;
 END LOOP; END IF;
 WHEN 3 THEN s:='PRODUCED';lbl:='ARTIFACT';
 SELECT value INTO STRICT candidate FROM pg_catalog.jsonb_array_elements(f->'candidates') WHERE value->>'id'=winner;
 good:=p_output->>'selected_id'=analysis->>'selected_id' AND p_output->>'format'=candidate->>'format' AND pg_catalog.length(pg_catalog.btrim(p_output->>'concept'))>0 AND pg_catalog.length(pg_catalog.btrim(p_output->>'asset_spec'))>2 AND pg_catalog.jsonb_typeof(p_output->'sequence')='array' AND pg_catalog.length(pg_catalog.btrim(p_output->>'caption'))>0 AND pg_catalog.cardinality(pg_catalog.regexp_split_to_array(pg_catalog.btrim(p_output->>'caption'),'[[:space:]]+')) BETWEEN 35 AND 90 AND (p_output->>'caption') ILIKE '%Moon Garden%' AND (p_output->>'caption') ILIKE '%comment MOON%' AND (p_output->>'cta') ILIKE '%comment MOON%' AND (p_output->>'caption') !~ '#[[:alnum:]_]' AND (p_output->>'estimated_cost_eur')::numeric=(candidate->>'cost_eur')::numeric AND pg_catalog.length(pg_catalog.btrim(p_output->'kpi'->>'metric'))>0 AND (p_output->'kpi'->>'baseline')::numeric=pg_catalog.round((candidate->>'leads')::numeric*1000/(candidate->>'reach')::numeric,2) AND (p_output->'kpi'->'target'->>'rate_per_1000')::numeric>(p_output->'kpi'->>'baseline')::numeric AND p_output->'kpi'->'target'->>'hypothesis'='true' AND pg_catalog.length(pg_catalog.btrim(p_output->'kpi'->>'measurement_window'))>0 AND pg_catalog.length(pg_catalog.btrim(p_output->>'contingency'))>0;
 IF good IS TRUE THEN good:=pg_catalog.jsonb_array_length(p_output->'sequence')>=3; END IF;
 IF good IS TRUE THEN FOR shot IN SELECT value FROM pg_catalog.jsonb_array_elements(p_output->'sequence') LOOP good:=good AND (shot->>'seconds')::numeric>0 AND pg_catalog.length(pg_catalog.btrim(shot->>'visual'))>0 AND pg_catalog.length(pg_catalog.btrim(shot->>'on_screen_text'))>0; END LOOP; END IF;
 WHEN 4 THEN s:='VALIDATED';lbl:='ACCEPTED';good:=p_output->>'all_pass'='true' AND pg_catalog.jsonb_typeof(p_output->'checks')='array';
 IF good IS TRUE THEN good:=pg_catalog.jsonb_array_length(p_output->'checks')>=8; END IF;
 IF good IS TRUE THEN FOR shot IN SELECT value FROM pg_catalog.jsonb_array_elements(p_output->'checks') LOOP good:=good AND shot->>'pass'='true' AND pg_catalog.length(pg_catalog.btrim(shot->>'name'))>0 AND pg_catalog.length(pg_catalog.btrim(shot->>'evidence'))>0; END LOOP; END IF;
 WHEN 5 THEN s:='DONE';lbl:='CLOSED';good:=p_output->>'mission'=f->>'mission' AND p_output->>'artifact_request_id'='LAB-ATLAS-H10-T06-CP3' AND p_output->>'selected_id'=analysis->>'selected_id' AND p_output->>'status'='DONE' AND prev->>'all_pass'='true';
 END CASE;
 IF good IS NOT TRUE THEN RAISE EXCEPTION 'ACCEPTANCE_REJECTED at step %',p_step; END IF;
 req:='LAB-ATLAS-H10-T06-CP'||p_step;
 INSERT INTO harness_lab_v1.runs(request_id,agent_id,workflow_version,caller_role,trace,outcome,task_contract) VALUES(req,a.agent_id,a.version,current_user,pg_catalog.jsonb_build_array(pg_catalog.jsonb_build_object('step',p_step,'state',s,'label',lbl,'output',p_output)),'PASS',a.task_contract-'fixture') RETURNING * INTO r;
 RETURN pg_catalog.jsonb_build_object('checkpoint',pg_catalog.to_jsonb(r),'next_step',CASE WHEN p_step<5 THEN p_step+1 END,'action',actions[p_step+1],'context',CASE WHEN p_step=3 THEN pg_catalog.jsonb_build_object('analysis',analysis,'artifact',p_output) END);
END;
$fn$;
REVOKE ALL ON FUNCTION harness_lab_v1.atlas_t06_step(integer,jsonb) FROM PUBLIC, anon, authenticated, service_role;