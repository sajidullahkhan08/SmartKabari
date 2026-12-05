select tablename,rowsecurity from pg_tables where schemaname='public' order by tablename;
select grantee,table_name,string_agg(privilege_type,', ' order by privilege_type) privileges from information_schema.role_table_grants where table_schema='public' and grantee in ('anon','authenticated') group by grantee,table_name order by table_name;
select routine_name,grantee,privilege_type from information_schema.role_routine_grants where routine_schema='public' and grantee='anon';
