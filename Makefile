.PHONY: check plan apply status test-idempotence

check:
	@for f in scripts/*.sh; do sh -n $$f || exit 1; done; echo "Syntax OK."

# Exit code 2 means "drift found", which is a normal plan result.
plan: check
	@./scripts/apply.sh --check || [ $$? -eq 2 ]

apply: check
	@./scripts/apply.sh

status: plan
	@rc-status --all
	@doas -n nft list ruleset

test-idempotence: check
	@./scripts/test-idempotence.sh
