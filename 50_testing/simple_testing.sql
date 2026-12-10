select hmx_crypt.f_encrypt
        (pi_value   => 'AbCd'
        ,pi_key     => 1
        ) as encrypted_value
from dual
/
-- 3EC62662D924DB09E781642FC3F28064
select hmx_crypt.f_decrypt
        (pi_value   => '3EC62662D924DB09E781642FC3F28064'
        ,pi_key     => 1
        ) as decrypted_value
from dual
/
select hmx_crypt.obfuscate_string
        (pi_string      => 'This is a Test String'
        ,pi_type        => '1*2' -- the way how to obfuscate, see the package 1*2 or 1...2 or 1~2
        ) as obfuscateed
from dual
/
-- T******************ng
