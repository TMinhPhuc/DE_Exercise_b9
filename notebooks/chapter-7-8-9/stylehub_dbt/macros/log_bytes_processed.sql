{% macro log_bytes_processed() %}
  {% if execute %}
    {% set ns = namespace(
      total_mb=0.0,
      model_jobs=[],
      missing_job_ids=[],
      project_id='',
      location='',
      rows=[]
    ) %}

    {% for res in results %}
      {% if res.node.resource_type == 'model' and res.adapter_response %}
        {% set bytes = (res.adapter_response.get('bytes_processed') or 0) | float %}
        {% set job_id = res.adapter_response.get('job_id') %}
        {% set proj = res.adapter_response.get('project_id') %}
        {% set loc = res.adapter_response.get('location') %}
        {% if proj and not ns.project_id %}{% set ns.project_id = proj %}{% endif %}
        {% if loc and not ns.location %}{% set ns.location = loc | lower %}{% endif %}
        {% do ns.model_jobs.append((res.node.name, bytes, job_id)) %}
        {% if bytes == 0 and job_id %}
          {% do ns.missing_job_ids.append("'" ~ job_id ~ "'") %}
        {% endif %}
      {% endif %}
    {% endfor %}

    {% set job_bytes_list = [] %}
    {% if ns.missing_job_ids | length > 0 and ns.project_id and ns.location %}
      {% set query %}
        SELECT
          job_id,
          COALESCE(total_bytes_processed, 0) AS bytes_processed
        FROM `{{ ns.project_id }}`.`region-{{ ns.location }}`.INFORMATION_SCHEMA.JOBS_BY_USER
        WHERE creation_time >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 1 HOUR)
          AND job_id IN ({{ ns.missing_job_ids | join(', ') }})
      {% endset %}
      {% set qr = run_query(query) %}
      {% if qr and qr.rows %}
        {% for r in qr.rows %}
          {% do job_bytes_list.append((r[0], (r[1] or 0) | float)) %}
        {% endfor %}
      {% endif %}
    {% endif %}

    {% for model_name, bytes, job_id in ns.model_jobs %}
      {% set item = namespace(b=bytes) %}
      {% if item.b == 0 and job_id %}
        {% for jid, jb in job_bytes_list %}
          {% if jid == job_id %}
            {% set item.b = jb %}
          {% endif %}
        {% endfor %}
      {% endif %}
      {% set mb = item.b / (1024 * 1024) %}
      {% set ns.total_mb = ns.total_mb + mb %}
      {% do ns.rows.append((model_name, mb)) %}
    {% endfor %}

    {% if ns.rows | length > 0 %}
      {% set line = '-' * 40 %}
      {{ log(line, info=True) }}
      {{ log('Model' ~ (' ' * 33) ~ 'MB', info=True) }}
      {{ log(line, info=True) }}

      {% for model_name, mb in ns.rows %}
        {% set scaled = (mb * 10000) | round | int %}
        {% set whole = (scaled // 10000) | string %}
        {% set frac_raw = (scaled % 10000) | string %}
        {% set frac = ('0' * (4 - (frac_raw | length))) ~ frac_raw %}
        {% set mb_str = whole ~ '.' ~ frac %}
        {% set name_pad = 30 - (model_name | length) %}
        {% set name_spaces = ' ' * (name_pad if name_pad > 1 else 1) %}
        {% set mb_pad = 10 - (mb_str | length) %}
        {% set mb_spaces = ' ' * (mb_pad if mb_pad > 0 else 0) %}
        {{ log(model_name ~ name_spaces ~ mb_spaces ~ mb_str, info=True) }}
      {% endfor %}

      {{ log(line, info=True) }}
      {% set total_scaled = (ns.total_mb * 10000) | round | int %}
      {% set total_whole = (total_scaled // 10000) | string %}
      {% set total_frac_raw = (total_scaled % 10000) | string %}
      {% set total_frac = ('0' * (4 - (total_frac_raw | length))) ~ total_frac_raw %}
      {% set total_str = total_whole ~ '.' ~ total_frac %}
      {% set total_mb_pad = 10 - (total_str | length) %}
      {% set total_mb_spaces = ' ' * (total_mb_pad if total_mb_pad > 0 else 0) %}
      {{ log('TOTAL' ~ (' ' * 25) ~ total_mb_spaces ~ total_str, info=True) }}
    {% endif %}
  {% endif %}
{% endmacro %}