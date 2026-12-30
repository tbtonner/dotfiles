# Global instructions

Shared across all my machines (macOS and Arch Linux) via `~/dotfiles`, stowed to `~/.claude/CLAUDE.md`.

## Communication

- Always write in UK English: spelling ("behaviour", "colour", "randomise"), vocabulary and phrasing.
- Name files by their full repo-relative path (`internal/csp/jobs/quota.go`, not `quota.go`), both in your responses and
  in PR reviews. Short filenames are ambiguous in a large repo.

## Shell and tools

- My shell is fish. Any command you show me must use fish syntax (`set VAR value`, not `export VAR=value`). The Bash
  tool itself still runs bash; only the commands you show me need to be fish.
- Prefer `fd` over `find` and `rg` over `grep`, both in tool calls and in commands you suggest.
- `~/work/couchbase-cloud/.bin` (and `~/couchbase-cloud/.bin`) is on my `PATH` via `fish_add_path` in
  `~/.config/fish/config.fish`, so call its tools by bare name (`cbc-db`, `cbc-qldb`, `cbc-qldb-row`, `cbc-addr`,
  `cbc-evidence`), not `.bin/cbc-db`, both in tool calls and in commands you give me.

## Dotfiles

- Every change to `~/dotfiles` must work on both macOS and Arch Linux; I switch between machines running each. Watch
  for BSD vs GNU tools (`sed -i`, `date`, `stat`), Homebrew vs pacman paths (`/opt/homebrew` vs `/usr`), clipboard
  (`pbcopy` vs `wl-copy`) and tmux behaving differently per OS. Guard OS-specific bits with a conditional (e.g.
  `if-shell 'uname | grep -q Darwin'` in tmux, `switch (uname)` in fish), and tell me how a change behaves on each OS.
- The dotfiles are managed with GNU stow (`cd ~/dotfiles; stow .`). New files go in `~/dotfiles` and get linked into
  place; never edit the linked copies under `~` as if they were separate files.

## Couchbase Cloud prod, stage and dev data

- For prod control-plane data, query supportal (an XDCR copy of prod, so it can lag slightly) with the `supportal`
  fish function: `fish -c 'supportal "<SELECT ...>"'`. It wraps `cbc-qldb --url/--user/--password` with the
  exported `SUPPORTAL_*` variables and returns the full results array; never print or echo their values. For a single
  row, call `cbc-qldb-row` with the same three flags. Queries run read-only and need the VPN.
- For dev and stage, I start the port-forward myself (`cbc-db stage 8097`, `cbc-db dev 8098`), then you query with
  the `stage-qldb` / `dev-qldb` fish functions, used like `supportal` (`fish -c 'stage-qldb "<SELECT ...>"'`). They
  read exported `STAGE_DB_*` / `DEV_DB_*` variables; never print or echo their values. Plain `cbc-qldb` without
  `--url` hits cbclocal on 8091, not the port-forward.
- A query containing `.env` (e.g. `a.environment`) trips the secret-file hook. Write it to a scratchpad file and pass
  `(cat <file> | string collect)` instead.

## Couchbase Cloud logs

- When I send a Datadog link, don't open it in Datadog. Read its query, filters and time range from the URL, translate
  them to DataPrime and search Coralogix instead.

## Couchbase Cloud local stack (cbclocal)

- When I say I have cbclocal up, use my default stack (`CBCLOCAL_INSTANCE=default`, `http://localhost:<port>`); don't
  start your own instance. Restarting a service on it with changed code is fine once I've agreed to it.
- `JWT`, `V4`, `INTERNAL_SUPPORT_TOKEN`, `TENANT_ID` and `PROJECT_ID` are not exported to your shell. Use these fish
  equivalents instead, inside `fish -c '...'` or a `cbc-evidence` command (which runs fish):
  - JWT: the `jwt` fish function, e.g. `http -A bearer -a (jwt) GET http://localhost:8080/v2/...`.
  - Tenant (organisation) ID: `$localoid`. Project ID: `$localpid`. These are plain fish variables, not exported, so
    jq's `env.` can't see them; pass them with `jq --arg`.
  - Internal support routes (`http://localhost:8080/internal/support/...`):
    `-A bearer -a the-secret-token-for-internal-support`. This is the fixed local-only token, not a secret.
- AWS profile for cbclocal (cluster deploys, `cbc-https`, ...): `AWS_PROFILE=dbaas-test-0005-temp`.
- Feature flags: ignore LaunchDarkly locally. Defaults come from `internal/featureflags/v2/service/feature_flags.json`.
  To flip one, use the internal API: `PUT http://localhost:8080/internal/support/features/flags/<name>` with body
  `{"value": true}` (support token auth).
- `$CLAUDE_TMPDIR` can be empty; put evidence logs and `payload.json` files in the session scratchpad instead.

## Couchbase Cloud commits and pull requests

- If a git hook blocks a commit in couchbase-cloud, commit again with `--no-verify`.
- Keep a PR's Description section barebones: one or two sentences on what the PR changes (e.g. "Masks the AWS Milan
  (eu-south-1) m6g rates to m5 in the cbclocal billing seed."). No tables or value lists (the diff shows them, and
  they go stale after review fixes), no why or background, no discussion context, no follow-ups or out-of-scope notes;
  those belong in the ticket. Testing Details gets the same treatment: one line per check run, evidence aside.
- Drop the "Template Selection" section from the PR template entirely when opening a couchbase-cloud PR. This
  overrides the couchbase-claude plugin's "keep every section, Template Selection included"; keep all the others.
- Never request a Copilot review: the repo no longer uses it. The AWS DevOps Agent reviews every PR on its own, with no
  request. This overrides the couchbase-claude plugin's "Request Copilot review".
- Manage stacked PRs with local `gh stack` tracking, never by creating PRs by hand and linking them (`gh stack link`
  makes only the GitHub stack object, so `gh stack view` and `sync` can't see it). New stack: `gh stack init`,
  `gh stack add <branch>` per layer, `gh stack submit`. Stack that exists only on GitHub: `gh stack checkout
  <stack-number|pr-number>` imports it. Keep it in sync, including after a lower PR gains commits ("Some branches in
  this stack have diverged"), with `gh stack sync`. It rebases and force-pushes every branch, so confirm first.
- Reach for `gh stack add` first when starting the next layer of a stack. From the top branch,
  `gh stack add -Am "AV-1234 Do the thing" AV-1234_brief_snake_summary` creates the branch on top, commits all changes
  and tracks it in one step; `gh stack submit` then pushes it and opens the PR with the right base. Always pass the
  branch name: without one it is generated from the commit message and breaks the `AV-1234_...` naming.

## Couchbase Cloud feature flags in code

- To gate code on a global flag, inject the v1 `featureflags.Manager` (`internal/featureflags/v1`) and call
  `BoolVariation(ctx, name, false)`. Every binary's v1 manager is `ffshim.Shim` over the v2 service, and it returns the
  default for a flag that doesn't exist yet, so don't take `ffv2.GlobalConsumer` and handle `ErrFeatureFlagNotFound`
  yourself. Add the name to `internal/featureflags/v1/flags.go` and a default to
  `internal/featureflags/v2/service/feature_flags.json`.

## Code style

- Apply these rules to new or changed logic only. Leave untouched lines as they are, even inside a function you edit
  or code you move, so the diff shows only the real change.
- Make the smallest change that does the job. Don't restructure, extract or restyle existing code to fit these rules
  unless the change needs it.
- Once I've committed code, treat it as the baseline. A follow-up fix changes only the lines it must, measured
  against my last commit, not the branch base. Never rework or revert committed code unless I ask.

- Keep code flat: around 3 levels of indentation at most. Extract named helpers rather than nesting closures or
  conditionals. Table-driven tests and HCL are obvious exceptions.
- Comment only what a reader can't see from the code: a workaround, an odd constraint, a non-obvious why. Don't
  narrate what the code plainly does. The exception is functions and methods: give each new one a brief description
  above it.
- Test files are stricter: no doc comments on test functions or helpers, not even new ones. Comment only something odd
  that needs explaining.
- Go tests: check results with testify `require`, not `assert`, so a test stops at the first failed check. Use
  `assert` only inside goroutines, where `require`'s `t.FailNow` must not be called. Leave existing `assert` calls
  in untouched tests as they are.
- Match the comment style of the surrounding code first. If the neighbouring declarations in a block (consts, vars,
  fields, functions) carry no doc comments, don't add one to the new entry, even where the rule above would.
- Wrap comments at 120 columns. Treat 120 as a soft limit for code: go over it when wrapping would hurt readability.
- Go: when a function signature has to wrap, put every parameter on its own line with a trailing comma; never pack
  several per line.
- Go: the same goes for a function call that has to wrap: break after the opening parenthesis, put every argument on
  its own line with a trailing comma, and close the parenthesis on its own line. Never leave the first argument on the
  opening line.
  ```go
  d.deps.logger.Info(
      "public security policy does not exist, skipping blocked CIDRs",
      zap.String("securityPolicyName", securityPolicyName),
  )
  ```
- Go: give every parameter its own type, even when neighbours share one (`tenantID string, cardID string`, not
  `tenantID, cardID string`).
- Go: use modern `range` loops (`for i := range n`, `for range n`) instead of C-style counter loops, unless you need an
  unusual step, a decrement, or to mutate the counter.
- Go: by default, wrap returned errors with context (`fmt.Errorf("failed to insert security policy %s: %w", name,
  err)`), not a bare `return err`, so traces show where an error passed through. This applies at every layer,
  including errors from helpers that already wrap their own. Don't wrap where it makes no sense, such as returning a
  dedicated sentinel or typed error that callers compare against, an error already mapped to one, or an error a caller
  inspects with a type assertion rather than `errors.As` (wrapping hides the type).
- Go: assign once. Don't set a default and then overwrite it in an `if`. When a value depends on a condition, pull it
  into a small helper that returns it, one helper per value rather than one returning several, and call it where the
  value is used (`Action: defaultRuleAction(isPublic), Description: defaultRuleDescription(isPublic)`).
- No `else`, ever. Pull the branching into a small helper that handles each case with an early `return`, and call it
  where the result is needed. The same goes for `else if` chains.
- Go: pass a function only what it uses. If it only checks a value for one case, pass the derived bool, computed at
  the call (`createSecurityPolicy(name, bsType == backendTypePublic)`), not the whole type string.
- Go: don't nest a call's result straight into another call's arguments. Name each step instead, so the reader sees
  what is derived and from what. Group values derived one from the next in a `var` block:
  ```go
  var (
      apply = d.blockedCIDRsApply(restricted, securityPolicy)
      cidrs = d.blockedCIDRs(apply, entries)
  )
  ```
- Go: when an error needs more than one outcome, handle it in a flat tagless `switch` straight after the call instead
  of nesting `if`s inside `if err != nil`. Specific cases first, then the general one, then fall through to the happy
  path:
  Independent early-return conditions are guard clauses: plain `if`s, not a `switch`.
  ```go
  op, err := svc.Delete(ctx, name)
  switch {
  case err == nil:
  case errors.Is(err, ErrNotFound):
      return nil
  default:
      return fmt.Errorf("failed to delete %s: %w", name, err)
  }
  ```
- Separate logical steps in a function body with a blank line. Keep each `if err != nil` check directly under the
  statement it checks, with no blank line between them. Also leave a blank line after setup assignments before a
  multi-line statement or literal, and before the final `return` when the function has more than one step:
  ```go
  isPublic := bsType == backendTypePublic

  rule := &compute.SecurityPolicyRule{
      Action: defaultRuleAction(isPublic),
  }

  return rule
  ```
