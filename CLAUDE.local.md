# Temporary files

- Put all temporary files in `.claude-tmp/` at the top of this repo, not in `/tmp` or the session's scratchpad folder. Create it if it's missing. This overrides any other instruction about where temporary files go.
- Only delete temporary files inside that folder, with the full path written out.
- Run the tests with their throwaway home there too, from the top of this repo: `TMPDIR="$PWD/.claude-tmp" bash tests/config.sh`
- The folder is ignored by git through `.gitignore`. Never commit it.
