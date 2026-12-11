create or replace package hmx_crypto
is
/* <hmx-annotations>
.HMX_OBJECT_USAGE: Encryption and decryption functionalities

.HMX_OBJECT_NOTES:
    Based on my prior work in 2019
    Check for ?HMX? for installation specific logic (and remove this comment if done!)


.HMX_DEVELOPER_NOTES: See HMX General Developer Notes
.HMX_OBJECT_VERSION: 2026-12-11 17:04:07 +01:00 v001
.HMX_DB_VERSION: Oracle Database 19c Enterprise Edition Release 19.0.0.0.0 - Production Version 19.33.0.1.0
.HMX_OBJECT_REPO: git@github.com:HermanMol/FL10a_crypt.git

** </hmx-annotations> */    -- ---------------------------------------------------------------------------------------------

    -- The DBMS_CRYPTO.DECRYPT might fail if the combination of value and key used in the decrypt
    -- were not in the encrypt call. So using a different key when decrypting a value than was used
    -- to encrypt is, will raise this -28871 exception. Our decrypt_string function will just return
    -- a NULL and suppress the -28871.

    exv_decrypt_failed constant number := -28817;
    exn_decrypt_failed exception;
    pragma exception_init(exn_decrypt_failed, -28817); -- = exv_decrypt_failed

    exv_ora_err_decrypt constant number := -20601;      -- An Oracle exception ocurred during decryption
    exn_ora_err_decrypt exception;
    pragma exception_init(exn_ora_err_decrypt, -20601); -- = exv_ora_err_decrypt

    exv_ora_err_encrypt constant number := -20602;      -- An Oracle exception ocurred during encryption
    exn_ora_err_encrypt exception;
    pragma exception_init(exn_ora_err_encrypt, -20602); -- = exv_ora_err_encrypt


    -- constants
    -- ?HMX? Environments
    k_dev_db    constant varchar2(3) := 'DEV';
    k_tst_db    constant varchar2(3) := 'TST';
    k_prd_db    constant varchar2(3) := 'PRD';

    -- ---------------------------------------------------------------------------------------------
    -- Public function that returns the encrypted input value as a hex string using the passed key.
    -- The returned hex string can be decrypted using function decrypt_string with the same key.
    function encrypt_string
        (pi_value   in varchar2
        ,pi_key     in varchar2
        )
    return varchar2
    deterministic;

    -- ---------------------------------------------------------------------------------------------
    -- Public function that returns the decrypted hex input value as a normal string using the passed key.
    -- The inputted hex string value should have been encrypted using function encrypt_string with the same key.
    function decrypt_string
        (pi_value   in varchar2
        ,pi_key     in varchar2
        )
    return varchar2
    deterministic;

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
        (pi_string  in varchar2         -- the string to obfuscate
        ,pi_type    in varchar2 := null -- the way how to obfuscate
        )
    return varchar2
    deterministic;

    -- ---------------------------------------------------------------------------------------------
    -- Public function that returns the current database environment: DEV, TST, PRD, ...
    -- This might come in handy if we change the physical database name to less obvious names.
    function get_env
    return varchar2
    deterministic;

    -- ---------------------------------------------------------------------------------------------
    -- Public function that returns true is we are on that database
    function is_tst_db return boolean deterministic;
    function is_dev_db return boolean deterministic;
    function is_prd_db return boolean deterministic;

    -- ---------------------------------------------------------------------------------------------
    -- Public function that returns the hash type. of the input source value.
    -- Argument
    -- pi_hash_type = the name of the hash type as used in DBMS_CRYPTO, like md5, sh256, etc
    --                Case insensitive. Default is SH512
    -- This determinstic function is mainly here to enable using hashing in SQL statements.
    function get_hash_type
        (pi_hash_type  in varchar2 := null
        )
    return number
    deterministic;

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
    deterministic;

end hmx_crypto;
/
