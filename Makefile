# Flutter is pinned with FVM (.fvmrc); every command goes through it.
FLUTTER := fvm flutter
DART := fvm dart
PACKAGES := packages/pokemon_api_client packages/pokemon_cache packages/pokemon_repository

.PHONY: get l10n format analyze test check run run-web

get:
	$(FLUTTER) pub get
	@for p in $(PACKAGES); do (cd $$p && $(DART) pub get) || exit 1; done

l10n:
	$(FLUTTER) gen-l10n

format:
	$(DART) format --output=none --set-exit-if-changed lib test packages

analyze:
	$(FLUTTER) analyze
	@for p in $(PACKAGES); do (cd $$p && $(DART) analyze --fatal-infos) || exit 1; done

test:
	$(FLUTTER) test
	@for p in $(PACKAGES); do \
		if [ -d $$p/test ]; then (cd $$p && $(DART) test) || exit 1; fi; \
	done

# Single verification command: must pass before proposing a commit.
check: format analyze test

run:
	$(FLUTTER) run

run-web:
	$(FLUTTER) run -d chrome
