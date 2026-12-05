# Lab 8 — Bandit 0–12

| Level | Command | Reasoning |
|-------|---------|-----------|
| 0 | `ssh bandit0@bandit.labs.overthewire.org -p 2220` then `cat readme` | The server listens on port 2220 instead of the default 22, so `-p 2220` is required to connect; `cat` prints the password stored in `readme`. |
| 1 | `cat ./-` | A bare `-` is interpreted by `cat` as standard input, so prefixing it with `./` forces the shell to treat it as a file path in the current directory. |
| 2 | `cat "./--spaces in this filename--"` | Quoting prevents the shell from splitting the name on spaces, and `./` stops `cat` from parsing the leading `--` as an option flag. |
| 3 | `ls -la inhere` then `cat inhere/...Hiding-From-You` | Files starting with a dot are hidden from plain `ls`, so `-a` reveals the hidden file inside `inhere`. |
| 4 | `file inhere/*` then `cat inhere/-file07` | All filenames look identical, so `file` inspects their contents to find the only ASCII text file among the binary ones. |
| 5 | `find inhere -type f -size 1033c ! -executable -exec cat {} +` | `find` filters the directory tree by exact byte size (`1033c`) and non-executable permissions to locate the single matching file. |
| 6 | `find / -user bandit7 -group bandit6 -size 33c 2>/dev/null` then `cat /var/lib/dpkg/info/bandit7.password` | Searching from `/` prints many permission errors, so `2>/dev/null` discards stderr and reveals the exact path `/var/lib/dpkg/info/bandit7.password`, which `cat` then reads. |
| 7 | `grep "millionth" data.txt` | `grep` searches the large text file line by line and prints only the line containing the keyword `millionth` next to the password. |
| 8 | `sort data.txt \| uniq -u` | `uniq` only detects adjacent duplicates, so the file must be sorted first before `-u` isolates the single line that appears once. |
| 9 | `strings data.txt \| grep "==="` | `data.txt` is binary, so `strings` extracts readable ASCII sequences and `grep` filters for the line preceded by `===`. |
| 10 | `base64 -d data.txt` | The file contains Base64-encoded text, and the `-d` flag decodes it back into the plain-text password. |
| 11 | `tr 'A-Za-z' 'N-ZA-Mn-za-m' < data.txt` | The text is rotated by 13 places (ROT13), so `tr` maps each uppercase and lowercase letter back by 13 positions. |
| 12 | `dir=$(mktemp -d) && cd "$dir"`, `xxd -r ~/data.txt > data`, then 8 decompression layers checked with `file`: `gzip -d` → `bzip2 -d` → `gzip -d` → `tar -xf` → `tar -xf` → `bzip2 -d` → `tar -xf` → `gzip -d`, then `cat data8` | Home is read-only, so work is done in a private `mktemp -d` directory; `xxd -r` converts the hex dump back to binary, and running `file` before each of the 8 decompression steps identifies whether to use `gzip`, `bzip2`, or `tar` until plain ASCII text remains. |
