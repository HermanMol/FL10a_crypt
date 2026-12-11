prompt *I: ScriptBOF hmx_install_all.sql

prompt ---------------------------------------------------------------------------------------------;
@hmx_spoolstart hmx_install_all.sql

@@..\..\package_specs\hmx_crypto.sql

@@..\..\package_bodies\hmx_crypto.sql

@hmx_report_invalid_all

@hmx_recompile_invalid_all

@hmx_report_invalid_all

begin
    hmx_log.log_msg(pi_log_msg=>'All HMX-objects installed script using hmx_install_all.sql.',pi_log_tags=>'INSTALL');
end;
/

prompt *I: ScriptEOF hmx_install_all.sql
@hmx_spoolfinish
prompt Done.
