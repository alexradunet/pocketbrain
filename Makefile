.PHONY: check plan apply status test-idempotence

check:
	@for f in install.sh scripts/*.sh $$(grep -rlE '^#!/bin/sh' common/rootfs/usr/local/bin roles/*/rootfs hosts/*/rootfs); do \
		sh -n $$f || exit 1; done; echo "Syntax OK."
	@try() { d=$$(mktemp -d); ./scripts/merge.sh "$$1" "$$2" $$d; rc=$$?; rm -rf $$d; \
		[ $$rc = 0 ] && echo "$$1$${2:+ $$2}: files merge, nothing required is missing."; }; \
	for r in server desktop laptop android; do try $$r "" || exit 1; done; \
	for h in hosts/*/; do try $$(cat $$h/role) $$(basename $$h) || exit 1; done

# Exit code 2 means "drift found", which is a normal plan result.
plan: check
	@./scripts/apply.sh --check || [ $$? -eq 2 ]

apply: check
	@./scripts/apply.sh

status:
	@fleet-status

test-idempotence: check
	@./scripts/test-idempotence.sh
