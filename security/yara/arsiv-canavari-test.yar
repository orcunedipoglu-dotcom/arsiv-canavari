rule EICAR_Antivirus_Test_String
{
    meta:
        description = "Harmless EICAR test string used to verify YARA operation"
        category = "test"
        reference = "https://www.eicar.org/download-anti-malware-testfile/"

    strings:
        $eicar = "EICAR-STANDARD-ANTIVIRUS-TEST-FILE!$H+H*"

    condition:
        $eicar
}
