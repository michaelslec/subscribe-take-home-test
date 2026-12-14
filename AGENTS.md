# Git workflow

Use one working branch. Keep each failing acceptance commit immediately before its fix.
Write short, imperative subjects that describe the behavior.

```text
test: expect duty on imported chocolates (red)
feat: apply import duty to exempt goods
```

## One behavior at a time

1. I describe the example. Write one acceptance test. Verify the intended failure and commit the test alone.
2. I describe the implementation. Follow my plan without changing approved expectations. Add unit tests for mistakes the acceptance tests could miss.
3. Run the full suite. Commit passing code and unit tests together. Commit any refactor separately while green.

If the example already passes, commit only new coverage. Skip `(red)` and implementation.

## Every commit

- Stage only relevant changes. Show me the staged diff and test result. Wait for my approval.
- After committing, show `git show --oneline --stat HEAD` and wait for my next instruction.
- Never push or rewrite history unless I ask.

Keep the test list in chat. Cover input lines, receipt output, and per-item rounding at 0%, 5%, 10%, and 15%.
Reserve the last 45 minutes for the README and a clean run of all three sample receipts.
