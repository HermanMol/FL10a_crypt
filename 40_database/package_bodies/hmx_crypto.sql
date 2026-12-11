create or replace package body hmx_crypto
is
/* <hmx-annotations>
.HMX_OBJECT_USAGE: Encryption and decryption functionalities

.HMX_OBJECT_NOTES:
    Based on my prior work in 2019
    Refer to DBMS_CRYPTO.DECRYPT - ORA-28817 ORA-06512 at DBMS_CRYPTO_FFI (Doc ID 956603.1)
    with respect to the dbms_crypto.decrypt function.
    Check for ?HMX? for installation specific logic (and remove this comment if done!)

.HMX_DEVELOPER_NOTES: See HMX General Developer Notes
.HMX_OBJECT_VERSION: 2026-12-11 17:04:03 +01:00 v001
.HMX_DB_VERSION: Oracle Database 19c Enterprise Edition Release 19.0.0.0.0 - Production Version 19.33.0.1.0
.HMX_OBJECT_REPO: git@github.com:HermanMol/FL10a_crypt.git

** </hmx-annotations> */    -- ---------------------------------------------------------------------------------------------

    -- Encryption/decryption private global constants
    k_default_hash_type constant number := dbms_crypto.hash_sh512;
    k_encryption_type   constant pls_integer    -- total encryption type
        := dbms_crypto.encrypt_aes256           -- means a 256 bit key = 256/8=32 bytes
        +  dbms_crypto.chain_cbc
        +  dbms_crypto.pad_pkcs5;
    k_charset           constant varchar2(9 char)   := 'AL32UTF8';    -- ?HMX? obligatory character set for decryption/encryption
    k_key_length        constant number             := 32;            -- minimum key length. if you change this also change function GET_RAW_CRYPT_KEY

    k_force             constant number(1) := 1;

    -- ---------------------------------------------------------------------------------------------
    -- Private function that does some logging (on not ;-) )
    procedure lprt
        (pi_msg     in varchar2
        ,pi_lvl     in number := 0   -- when > 0 then always (e.g. error)
        )
    is
    begin
        if sign(pi_lvl) = 0
        then
            $IF $$tracemode $THEN
                dbms_output.put_line(pi_msg);
            $END
            null;
        else
            dbms_output.put_line(pi_msg);
        end if;
    end lprt;

    -- ---------------------------------------------------------------------------------------------
    -- Private function that returns a valid raw for the encryption key - as raw
    function get_crypt_key
        (pi_key     in varchar2
        )
    return raw
    as
        l_entry     varchar2(32767 char);
        l_length    number(6);
        l_key       clob;
        l_raw       raw(32767);        -- stores 256-bit encryption key. SEE k_key_length!!
    begin
        lprt('*TRACE* Start get_crypt_key(' || nvl(pi_key,'nill') || ')');
        if pi_key is null
        then
            raise_application_error(-20000,'Error: ' || $$plsql_unit || '.GET_CRYPT_KEY REQUIRES AN INPUT KEY VALUE.');
        end if;
        l_entry  := pi_key || '@' || get_env();    -- dependent on the database!
        l_length := greatest(k_key_length,length(l_entry));
        -- ?HMX? change the translate into something different
        -- DO NOT CHANGE THE L_KEY CREATION ONCE IT HAS BEEN USED!!
        l_key := replace(initcap(rpad(l_entry||':',l_length,translate(lower(l_entry),'0123456789afkpuz','02893651347$ # %'))),' ','.');
        l_raw := dbms_crypto.hash(src => l_key,typ => dbms_crypto.hash_sh512 );   -- ?HMX?
        loop
            exit when utl_raw.length(l_raw) > k_key_length;
            l_raw := utl_raw.concat(l_raw,l_raw);
        end loop;
        l_raw := utl_raw.substr(l_raw,-k_key_length);
        return l_raw;
    end get_crypt_key;

    -- ---------------------------------------------------------------------------------------------
    -- Public function that returns the encrypted input value as a hex string using the passed key.
    -- The returned hex string can be decrypted using function decrypt_string with the same key.
    function encrypt_string
        (pi_value   in varchar2
        ,pi_key     in varchar2
        )
    return varchar2
    deterministic
    as
        l_encrypted_raw     raw(32767);             -- stores encrypted binary text
        l_encrypted_hex     varchar2(32767 char);   -- stores encrypted binary text in hex fomat as varchar2
    begin
        lprt('*TRACE* Start encrypt_string(' || nvl(pi_value,'nill') || ',' || nvl(pi_key,'nill') || ')');
        l_encrypted_raw := dbms_crypto.encrypt
            (src => utl_i18n.string_to_raw(pi_value,k_charset)
            ,typ => k_encryption_type
            ,key => get_crypt_key(pi_key)
            );
        l_encrypted_hex := rawtohex (l_encrypted_raw);
        return l_encrypted_hex;
    exception
        when others
        then
            lprt
                (sqlerrm
                    || chr(10) || 'While executing ' || $$plsql_unit || '.encrypt_string'
                    || '(' || nvl(pi_value,'nill')
                    || ',' || nvl(pi_key,'nill')
                    || ')'
                    || chr(10) || '------ Error Backtrace ------'
                    || chr(10) || dbms_utility.format_error_backtrace()
                    || chr(10) || dbms_utility.format_call_stack()
                ,k_force);
            if sqlcode between -20999 and -20000
            then
                raise;
            else
                raise_application_error(exv_ora_err_encrypt
                                       ,'Oracle exception ' || sqlcode()
                                        || ' occured during ' || $$plsql_unit || '.encrypt_string'
                                        );
            end if;
    end encrypt_string;

    -- ---------------------------------------------------------------------------------------------
    -- Public function that returns the decrypted hex input value as a normal string using the passed key.
    -- The inputted hex string value should have been encrypted using function encrypt_string with the same key.
    function decrypt_string
        (pi_value   in varchar2
        ,pi_key     in varchar2
        )
    return varchar2
    deterministic
    as
        l_decrypted_raw     raw(32767);             -- stores decrypted binary text
        l_decrypted_char    varchar2(32767 char);   -- stores decrypted binary text as varchar2
    begin
        lprt('*TRACE* Start decrypt_string(' || nvl(pi_value,'nill') || ',' || nvl(pi_key,'nill') || ')');
        l_decrypted_raw := dbms_crypto.decrypt
            (src => hextoraw(pi_value)
            ,typ => k_encryption_type
            ,key => get_crypt_key(pi_key)
            );
        l_decrypted_char := utl_i18n.raw_to_char(l_decrypted_raw,k_charset);
        return l_decrypted_char;
    exception
        when exn_ora_err_decrypt
        then
            return null;
        when others
        then
            lprt
                (sqlerrm
                    || chr(10) || 'While executing ' || $$plsql_unit || '.decrypt_string'
                    || '(' || nvl(pi_value,'nill')
                    || ',' || nvl(pi_key,'nill')
                    || ')'
                    || chr(10) || '------ Error Backtrace ------'
                    || chr(10) || dbms_utility.format_error_backtrace()
                    || chr(10) || dbms_utility.format_call_stack()
                ,k_force);
            if sqlcode between -20999 and -20000
            then
                raise;
            else
                raise_application_error(exv_ora_err_decrypt
                                       ,'Oracle exception ' || sqlcode()
                                        || ' occured during ' || $$plsql_unit || '.decrypt_string'
                                        || chr(10) || sqlerrm
                                       );
            end if;
    end decrypt_string;

    -- ---------------------------------------------------------------------------------------------
    -- Public function that partially obfuscates the passed string
    -- When length < 8 the ******** is returned
    -- Default is to return the first character + '???' + the last two characters
    -- Examples:
    --   INPUT                       type=1*2                    1...2      1~2       ELSE
    --   --------------------------  --------------------------  --------   --------  --------
    --   12345678                    1*****78                    1(...)78   1~78      1???78
    --   12345678901234567890        1*****************90        1(...)90   1~90      1???90
    --   1234                        ********                    ********   ********  ********
    --   ABCDEFGHIJKLMNOPQRSTUVWXYZ  A***********************YZ  A(...)YZ   A~YZ      A???YZ
    --   abcdefghijklmnopqrstuvwxyz  a***********************yz  a(...)yz   a~yz      a???yz
    function obfuscate_string
        (pi_string      in varchar2         -- the string to obfuscate
        ,pi_type        in varchar2 := null -- the way how to obfuscate
        )
    return varchar2
    deterministic
    as
        l_rc    varchar2(4000 char);
        l_type  varchar2(10 char);
    begin
        l_type := nvl(pi_type,'1???2');
        if length(nvl(pi_string,'.')) < 8
        then
            l_rc := '********';
        else
            l_rc :=
                case l_type
                    when '1*2'   then regexp_replace(pi_string, '(^.{1})(.*?)(.{2}$)','\1'||rpad('*',length(pi_string)-3,'*')||'\3',1,1,'i')
                    when '1...2' then regexp_replace(pi_string, '(^.{1})(.*?)(.{2}$)','\1'||'(...)'||'\3',1,1,'i')
                    when '1~2'   then regexp_replace(pi_string, '(^.{1})(.*?)(.{2}$)','\1'||'~'||'\3',1,1,'i')
                    else regexp_replace(pi_string, '(^.{1})(.*?)(.{2}$)','\1'||('???')||'\3',1,1,'i')
                end;
        end if;
        return l_rc;
    end obfuscate_string;

    -- ---------------------------------------------------------------------------------------------
    -- Public function that returns the current database environment: DEV, TST, PRD, ...
    function get_env
    return varchar2
    deterministic
    as
        l_dbenv    varchar2(3 char);
    begin
        -- ?HMX? the last three positions of the db_name
        l_dbenv := upper(substr(sys_context('userenv','db_name'),-3));
        return l_dbenv;
    end get_env;

    -- ---------------------------------------------------------------------------------------------
    -- Public function that returns true is we are on that database
    -- This might come in handy if we change the physical database name to less obvious names.
    function is_tst_db return boolean deterministic as begin return ( get_env = k_tst_db ); end is_tst_db;
    function is_dev_db return boolean deterministic as begin return ( get_env = k_dev_db ); end is_dev_db;
    function is_prd_db return boolean deterministic as begin return ( get_env = k_prd_db ); end is_prd_db;

    -- ---------------------------------------------------------------------------------------------
    -- Public function that returns the hash type. of the input source value.
    -- Argument
    -- pi_hash_type = the name of the hash type as used in DBMS_CRYPTO, like md5, sh256, etc
    --                Case insensitive. Default is SH512
    -- This determinstic function is mainly here to enable hashing in SQL statements.
    function get_hash_type
        (pi_hash_type  in varchar2 := null
        )
    return number
    deterministic
    as
    begin
        return
            case upper(pi_hash_type)
                when 'MD5'   then dbms_crypto.hash_MD5
                when 'SH1'   then dbms_crypto.hash_SH1
                when 'SH256' then dbms_crypto.hash_SH256
                when 'SH384' then dbms_crypto.hash_SH384
                when 'SH512' then dbms_crypto.hash_SH512
                else null
            end;
    end get_hash_type;

    -- ---------------------------------------------------------------------------------------------
    -- Public function that returns the hash of the input source value.
    -- The returned hash cannot be un-hashed. You can validate a string by hashing it and comparing
    -- it to the first time. Example password: store the hashed password and compare an input source
    -- with the stored (hashed) password. Nobody can reconstruct the password from
    -- the hashed value (at this moment 2026-12-11 with limited resources...)
    -- Arguments:
    -- pi_hash_src  = the optional source to be hashed. If none is entered a unique SYS_GUID is used
    -- pi_hash_type = the optional hash type. If none is passed, the HASH_SH512 is used.
    function hash_string
        (pi_hash_src   in varchar2 := null
        ,pi_hash_type  in number   := null
        )
    return varchar2
    deterministic
    as
        l_hash_src      clob   := empty_clob();
        l_hash_type     number;
        l_hashed_raw    raw(32767);
        l_return_char   varchar2(32767 char);
    begin
        l_hash_src   := to_clob( coalesce(pi_hash_src,lower(sys_guid() ) ) );
        l_hash_type  := coalesce(pi_hash_type,k_default_hash_type);
        l_hashed_raw := dbms_crypto.hash
                        (src => l_hash_src
                        ,typ => l_hash_type
                        );
        l_return_char := rawtohex(l_hashed_raw);
        return l_return_char;
    end hash_string;

-- -------------------------------------------------------------------------------------------------
-- Package constructor
begin
    lprt('*TRACE* Loading package ' || $$plsql_unit || '.');

end hmx_crypto;
/
