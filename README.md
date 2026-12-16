# Payment Ledger CI

Run in Git Bash from this folder:

```bash
bash scripts/check_ledger.sh
bash scripts/generate_ledger.sh batches > REPORT.md
```

The sample compares byte-for-byte against the expected report: 5 transactions,
$2300 approved, 2 issues, and 1 transaction strictly above 950. The report uses
the instructor's exact output format. All CSV data is synthetic.

## GitHub sequence (not run locally)

1. Create the empty public repository named as specified in the assignment after
   confirming publication of the student ID. Push only `main` first: it contains
   the bootstrap workflow. Wait for `ledger-ci-gate` to complete.
2. Activate `Protect Main` targeting the default branch. Require pull requests
   (0 approvals), the `ledger-ci-gate` check and an up-to-date branch. Leave the
   bypass list empty.
3. Push `feature/build-pipeline` and open PR #1 into `main`. Wait for green;
   confirm the Job Summary and `payment-ledger-report` artifact, then merge.
4. Pull the merged main and branch to `feature/test-ci-gate`. Use the instructor's
   two fictional defects. Open PR #2 and wait for the failed run. Confirm the merge
   is blocked and retain the run link before pushing the fix to the same PR.
5. Remove the two defects and add the instructor's valid TX2006 row. After green
   and an unblocked merge, merge PR #2. Verify the latest main run's summary
   and artifact, then submit the public repository URL.
