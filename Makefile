.PHONY: check diff try try-end plan apply status doctor test-idempotence

check:
	@for f in install.sh scripts/*.sh $$(grep -rlE '^#!/bin/sh' common/rootfs/usr/local/bin layers/*/rootfs hosts/*/rootfs) \
		$$(find common layers hosts -path '*/rootfs/etc/profile.d/*.sh'); do \
		sh -n $$f || exit 1; done; echo "Syntax OK."
	@try() { d=$$(mktemp -d); ./scripts/merge.sh "$$1" $$d; rc=$$?; rm -rf $$d; \
		[ $$rc = 0 ] && echo "$$1: files merge, nothing required is missing."; }; \
	hosts=$$(./scripts/merge.sh --hosts) || exit 1; for h in $$hosts; do try $$h || exit 1; done

# What the files here change on each host, against origin/main or BASE=COMMIT. No root, no machine touched.
diff: check
	@./scripts/diff.sh $(BASE)

# Try the current commit on one host before main: make try HOST=laptop
try: check
	@./scripts/try.sh "$(HOST)"

try-end:
	@./scripts/try.sh --end "$(HOST)"

# Exit code 2 means "drift found", which is a normal plan result.
plan: check
	@./scripts/apply.sh --check || [ $$? -eq 2 ]

apply: check
	@./scripts/apply.sh

status:
	@fleet-status

doctor:
	@fleet-doctor

test-idempotence: check
	@./scripts/test-idempotence.sh
