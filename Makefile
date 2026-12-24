.PHONY: check plan apply status test-idempotence

check:
	@for f in scripts/*.sh hosts/*/*.sh; do sh -n $$f || exit 1; done; echo "Syntax OK."
	@for h in hosts/*/; do h=$$(basename $$h); d=$$(mktemp -d); ./scripts/merge.sh $$h $$d; rc=$$?; \
		rm -rf $$d; [ $$rc = 0 ] || exit 1; echo "$$h: files merge, nothing required is missing."; done

# Exit code 2 means "drift found", which is a normal plan result.
plan: check
	@./scripts/apply.sh --check || [ $$? -eq 2 ]

apply: check
	@./scripts/apply.sh

status: plan
	@rc-status --all
	@doas nft list ruleset

test-idempotence: check
	@./scripts/test-idempotence.sh
