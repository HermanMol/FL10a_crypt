declare

    l_input_string      varchar2(32767 char);
    l_encrypted_string  varchar2(32767 char);
    l_decrypted_string  varchar2(32767 char);
    l_obfuscated_string varchar2(32767 char);
    l_hashed_string     varchar2(32767 char);
    k_key  constant varchar2(200) := 'Secret Key String Here in This Constant';

begin

    prt('*I: Start test');
    prt('*I: Key = ]' || k_key || '[');
    l_input_string := 'This is a Test String on 10-12-2026 14:46 +01:05';
    prt('*I: String to encrypt         = ]' || l_input_string || '[');

    l_encrypted_string := hmx_crypto.encrypt_string
                            (pi_value   => l_input_string    --'AbCdE'
                            ,pi_key     => k_key
                            );
    prt('*I: Encrypted string          = ]' || l_encrypted_string || '[');

    l_decrypted_string := hmx_crypto.decrypt_string
                            (pi_value   => l_encrypted_string
                            ,pi_key     => k_key
                            ); 
    prt('*I: Decrypted string          = ]' || l_decrypted_string || '[');

    l_obfuscated_string := hmx_crypto.obfuscate_string
        (pi_string      => l_decrypted_string
        ,pi_type        => '1*2' -- the way how to obfuscate, see the package 1*2 or 1...2 or 1~2
        );
    prt('*I: Obfuscated string (1*2)   = ]' || l_obfuscated_string || '[');
    l_obfuscated_string := hmx_crypto.obfuscate_string
        (pi_string      => l_decrypted_string
        ,pi_type        => '1...2' -- the way how to obfuscate, see the package 1*2 or 1...2 or 1~2
        );
    prt('*I: Obfuscated string (1...2) = ]' || l_obfuscated_string || '[');
    l_obfuscated_string := hmx_crypto.obfuscate_string
        (pi_string      => l_decrypted_string
        ,pi_type        => '1~2' -- the way how to obfuscate, see the package 1*2 or 1...2 or 1~2
        );
    prt('*I: Obfuscated string (1~2)   = ]' || l_obfuscated_string || '[');

    l_hashed_string := hmx_crypto.hash_string
            (pi_hash_src    => l_input_string
            ,pi_hash_type   => hmx_crypto.get_hash_type('sh256')
            );
    prt('*I: hashed string (hex)       = ]' || l_hashed_string || '[');

    prt('*I: End test');

exception
    when others
    then
        prt('*E: ' || sqlerrm );
        prt(dbms_utility.format_error_backtrace() );
        prt(dbms_utility.format_call_stack() );

end;
