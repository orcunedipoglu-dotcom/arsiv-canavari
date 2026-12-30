# YARA test rules

This directory contains a small, deterministic rule set for validating the
local YARA installation. It identifies the standard EICAR antivirus test
string only. EICAR is harmless test data, not malware. These rules are not a
general malware detection pack and must not be treated as a security verdict.

Run the test from the repository root:

```sh
./scripts/security-smoke.sh
```

To scan a file manually:

```sh
yara security/yara/arsiv-canavari-test.yar /path/to/file
```
