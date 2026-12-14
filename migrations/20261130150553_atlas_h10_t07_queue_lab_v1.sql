INSERT INTO harness_lab_v1.agents(agent_id,version,input_value,factors,task_contract) VALUES ('ATLAS-T07',1,0,ARRAY[1,1,1],$fixture${"task":"LAB_ONLY","protocol":"H10-T07","production_actions":false,"fixtures":[{"id":"A","priority":80,"dependencies":[],"mission":"Write a complete English Instagram caption for fictional Cloud Orchard free printable botanical coloring sampler.","acceptance":"JSON {caption,cta}; 35–60 words, exact phrase Cloud Orchard, explicit Comment CLOUD CTA, no hashtags, no unsupported performance or health claims. Actual usable caption.","brand":"Paper Orbit (fictional)","audience":"Adults who enjoy calm coloring","keyword":"CLOUD"},{"id":"B","priority":100,"dependencies":["A"],"mission":"Quality review and creative variant of the actual persisted A caption.","acceptance":"JSON {source_caption,word_count,checks:[{name,pass,evidence}],variant,cta}; source_caption exact persisted A caption; accurate whitespace-separated word_count; at least 4 truthful checks covering length, product, CTA, claims/hashtags; distinct English variant 35–60 words preserving Cloud Orchard and Comment CLOUD CTA, no hashtags or unsupported claims. Use actual A artifact, not invented.","keyword":"CLOUD"},{"id":"C","priority":90,"dependencies":[],"mission":"Analyze fictional lead generation alternatives and give an executable decision.","acceptance":"JSON {rates:[{id,rate,eligible}],selected_id,rationale,next_action}; calculate leads per 1000 reach rounded to 2 decimals; budget <= 20 EUR; reach >= 1500; select highest eligible rate, lower cost tie-break; rationale and concrete next action without posting.","options":[{"id":"X","reach":3000,"leads":15,"cost_eur":12},{"id":"Y","reach":2500,"leads":20,"cost_eur":18},{"id":"Z","reach":1800,"leads":27,"cost_eur":35}]}]}$fixture$::jsonb);
CREATE FUNCTION harness_lab_v1.atlas_t07_step(p_step integer,p_task text,p_output jsonb) RETURNS jsonb
LANGUAGE plpgsql SECURITY INVOKER SET search_path TO '' AS $fn$
DECLARE a harness_lab_v1.agents%ROWTYPE; r harness_lab_v1.runs%ROWTYPE; f jsonb; t jsonb; selected jsonb; queue jsonb:='[]'; eligible jsonb:='[]'; dep_context jsonb:='{}'; d text; tid text; k integer; n integer; state text; lbl text; req text; good boolean; deps_done boolean; best_priority integer:=-2147483648; active_task text; active_count integer:=0; claim jsonb; art jsonb; val jsonb; source_caption text; caption text; candidate jsonb; submitted jsonb; out jsonb;
BEGIN
 PERFORM pg_catalog.pg_advisory_xact_lock(3011270701::bigint);
 SELECT * INTO STRICT a FROM harness_lab_v1.agents WHERE agent_id='ATLAS-T07';
 f:=a.task_contract->'fixtures';
 FOR t IN SELECT value FROM pg_catalog.jsonb_array_elements(f) ORDER BY value->>'id' LOOP
 tid:=t->>'id';
 SELECT count(*)::integer INTO k FROM harness_lab_v1.runs WHERE agent_id=a.agent_id AND request_id LIKE 'LAB-ATLAS-H10-T07-'||tid||'-CP%';
 IF k NOT BETWEEN 0 AND 3 THEN RAISE EXCEPTION 'INVALID_QUEUE_STATE'; END IF;
 state:=CASE k WHEN 0 THEN 'READY' WHEN 1 THEN 'CLAIMED' WHEN 2 THEN 'PRODUCED' ELSE 'DONE' END;
 IF k IN (1,2) THEN active_count:=active_count+1; active_task:=tid; END IF;
 deps_done:=true;
 FOR d IN SELECT value FROM pg_catalog.jsonb_array_elements_text(t->'dependencies') LOOP
 IF NOT EXISTS(SELECT 1 FROM harness_lab_v1.runs WHERE request_id='LAB-ATLAS-H10-T07-'||d||'-CP3' AND trace->0->>'state'='DONE' AND trace->0->'output'->>'all_pass'='true') THEN deps_done:=false; END IF;
 END LOOP;
 queue:=queue||pg_catalog.jsonb_build_array(pg_catalog.jsonb_build_object('id',tid,'priority',t->'priority','dependencies',t->'dependencies','state',state,'eligible',k=0 AND deps_done));
 IF k=0 AND deps_done THEN
 eligible:=eligible||pg_catalog.jsonb_build_array(tid);
 IF (t->>'priority')::integer>best_priority THEN selected:=t;best_priority:=(t->>'priority')::integer;END IF;
 END IF;
 END LOOP;
 IF p_step=0 AND p_task IS NULL AND p_output IS NULL THEN
 IF active_count<>0 THEN RAISE EXCEPTION 'INCOMPLETE_PRIOR_TASK'; END IF;
 IF selected IS NULL THEN RETURN pg_catalog.jsonb_build_object('status',CASE WHEN NOT EXISTS(SELECT 1 FROM pg_catalog.jsonb_array_elements(queue) q WHERE q->>'state'<>'DONE') THEN 'ALL_DONE' ELSE 'BLOCKED' END,'queue',queue,'eligible_ids',eligible,'next_step',NULL); END IF;
 FOR d IN SELECT value FROM pg_catalog.jsonb_array_elements_text(selected->'dependencies') LOOP
 SELECT trace->0->'output' INTO STRICT art FROM harness_lab_v1.runs WHERE request_id='LAB-ATLAS-H10-T07-'||d||'-CP2';
 dep_context:=dep_context||pg_catalog.jsonb_build_object(d,art);
 END LOOP;
 RETURN pg_catalog.jsonb_build_object('status','ACTIVE','queue',queue,'eligible_ids',eligible,'selected_id',selected->>'id','fixture',selected,'dependency_artifacts',dep_context,'next_step',1,'action','CLAIM: submit selected ID and NULL output; engine records claim.'); END IF;
 IF p_step IS NULL OR p_step NOT BETWEEN 1 AND 3 OR p_task IS NULL THEN RAISE EXCEPTION 'INVALID_TRANSITION'; END IF;
 SELECT value INTO STRICT t FROM pg_catalog.jsonb_array_elements(f) WHERE value->>'id'=p_task;
 SELECT count(*)::integer INTO k FROM harness_lab_v1.runs WHERE agent_id=a.agent_id AND request_id LIKE 'LAB-ATLAS-H10-T07-'||p_task||'-CP%';
 IF p_step<>k+1 THEN RAISE EXCEPTION 'INVALID_TRANSITION expected step %',k+1; END IF;
 IF p_step=1 THEN
 IF active_count<>0 OR p_task IS DISTINCT FROM selected->>'id' OR p_output IS NOT NULL THEN RAISE EXCEPTION 'INVALID_SELECTION'; END IF;
 out:=pg_catalog.jsonb_build_object('task_id',p_task,'priority',t->'priority','dependencies',t->'dependencies','eligible_ids',eligible,'selection_reason','Highest priority eligible task; dependencies DONE; tie by ID.');
 sTATE:='CLAIMED';lbl:='CLAIM';
 ELSE
 IF active_count<>1 OR active_task IS DISTINCT FROM p_task OR pg_catalog.jsonb_typeof(p_output) IS DISTINCT FROM 'object' THEN RAISE EXCEPTION 'INVALID_ACTIVE_TASK'; END IF;
 SELECT trace->0->'output' INTO STRICT claim FROM harness_lab_v1.runs WHERE request_id='LAB-ATLAS-H10-T07-'||p_task||'-CP1';
 IF p_step=2 THEN
 good:=false;
 IF p_task='C' THEN
 good:=p_output->>'selected_id'='Y' AND pg_catalog.length(pg_catalog.btrim(p_output->>'rationale'))>0 AND pg_catalog.length(pg_catalog.btrim(p_output->>'next_action'))>0 AND pg_catalog.jsonb_typeof(p_output->'rates')='array';
 IF good IS TRUE THEN good:=pg_catalog.jsonb_array_length(p_output->'rates')=pg_catalog.jsonb_array_length(t->'options'); END IF;
 IF good IS TRUE THEN FOR candidate IN SELECT value FROM pg_catalog.jsonb_array_elements(t->'options') LOOP
 SELECT value INTO submitted FROM pg_catalog.jsonb_array_elements(p_output->'rates') WHERE value->>'id'=candidate->>'id';
 good:=good AND submitted IS NOT NULL AND (submitted->>'rate')::numeric=pg_catalog.round((candidate->>'leads')::numeric*1000/(candidate->>'reach')::numeric,2) AND (submitted->>'eligible')::boolean=((candidate->>'cost_eur')::numeric<=20 AND (candidate->>'reach')::integer>=1500);
 END LOOP;END IF;
 ELSE
 caption:=CASE WHEN p_task='A' THEN p_output->>'caption' ELSE p_output->>'variant' END;
 good:=pg_catalog.cardinality(pg_catalog.regexp_split_to_array(pg_catalog.btrim(caption),'[[:space:]]+')) BETWEEN 35 AND 60 AND caption LIKE '%Cloud Orchard%' AND caption ILIKE '%Comment CLOUD%' AND p_output->>'cta' ILIKE '%Comment CLOUD%' AND caption !~ '#[[:alnum:]_]' AND (p_output->>'cta') !~ '#[[:alnum:]_]';
 IF p_task='B' THEN
 SELECT trace->0->'output'->>'caption' INTO STRICT source_caption FROM harness_lab_v1.runs WHERE request_id='LAB-ATLAS-H10-T07-A-CP2';
 good:=good AND p_output->>'source_caption'=source_caption AND caption<>source_caption AND (p_output->>'word_count')::integer=pg_catalog.cardinality(pg_catalog.regexp_split_to_array(pg_catalog.btrim(source_caption),'[[:space:]]+')) AND pg_catalog.jsonb_typeof(p_output->'checks')='array';
 IF good IS TRUE THEN good:=pg_catalog.jsonb_array_length(p_output->'checks')>=4; END IF;
 IF good IS TRUE THEN FOR submitted IN SELECT value FROM pg_catalog.jsonb_array_elements(p_output->'checks') LOOP good:=good AND submitted->>'pass'='true' AND pg_catalog.length(pg_catalog.btrim(submitted->>'name'))>0 AND pg_catalog.length(pg_catalog.btrim(submitted->>'evidence'))>0; END LOOP; END IF;
 END IF;
 END IF;
 IF good IS NOT TRUE THEN RAISE EXCEPTION 'ARTIFACT_REJECTED'; END IF;
 out:=p_output;state:='PRODUCED';lbl:='ARTIFACT';
 ELSE
 good:=p_output->>'all_pass'='true' AND pg_catalog.jsonb_typeof(p_output->'checks')='array';
 IF good IS TRUE THEN good:=pg_catalog.jsonb_array_length(p_output->'checks')>=4; END IF;
 IF good IS TRUE THEN FOR submitted IN SELECT value FROM pg_catalog.jsonb_array_elements(p_output->'checks') LOOP good:=good AND submitted->>'pass'='true' AND pg_catalog.length(pg_catalog.btrim(submitted->>'name'))>0 AND pg_catalog.length(pg_catalog.btrim(submitted->>'evidence'))>0; END LOOP; END IF;
 IF good IS NOT TRUE THEN RAISE EXCEPTION 'VALIDATION_REJECTED'; END IF;
 out:=p_output;state:='DONE';lbl:='CLOSED';
 END IF;
 END IF;
 req:='LAB-ATLAS-H10-T07-'||p_task||'-CP'||p_step;
 INSERT INTO harness_lab_v1.runs(request_id,agent_id,workflow_version,caller_role,trace,outcome,task_contract) VALUES(req,a.agent_id,a.version,current_user,pg_catalog.jsonb_build_array(pg_catalog.jsonb_build_object('step',p_step,'task_id',p_task,'state',state,'label',lbl,'output',out)),'PASS',a.task_contract-'fixtures') RETURNING * INTO r;
 RETURN pg_catalog.jsonb_build_object('checkpoint',pg_catalog.to_jsonb(r),'selected_id',p_task,'next_step',CASE WHEN p_step<3 THEN p_step+1 END,'action',CASE p_step WHEN 1 THEN 'PRODUCE: submit actual artifact according to initial fixture and dependency artifacts.' WHEN 2 THEN 'VALIDATE_AND_CLOSE: review persisted artifact, submit {all_pass:true,checks:[{name,pass,evidence}]} with at least four truthful checks; stop after DONE.' END,'status',CASE WHEN p_step=3 THEN 'DONE' ELSE 'ACTIVE' END);
END;
$fn$;
REVOKE ALL ON FUNCTION harness_lab_v1.atlas_t07_step(integer,text,jsonb) FROM PUBLIC, anon, authenticated, service_role;