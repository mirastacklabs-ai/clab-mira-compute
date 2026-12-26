# SPDX-License-Identifier: Apache-2.0
# Course developer targets. All tools run in containers: install nothing on the host.
# `mira` is a download into the gitignored .dev/, not an install.

DOCKER      ?= docker --context colima
# Where labs run; the node image must be there.
LAB_DOCKER  ?= docker --context colima-mira-lab
LAB_CONTEXT ?= colima-mira-lab
# core's home for validate and verify. Not MIRA_LAB_HOME on purpose: the real ~/.mira-lab is never used.
LAB_HOME    ?= $(CURDIR)/.dev/home

VERSION      := $(shell awk '$$1 == "version:" {print $$2}' course.yaml)
IMAGE        := ghcr.io/mirastacklabs-ai/mira-compute-node
MIRA_VERSION := 0.3.0
MIRA         := .dev/mira
MIRA_OS      := $(shell uname -s | tr '[:upper:]' '[:lower:]')
MIRA_ARCH    := $(patsubst x86_64,amd64,$(patsubst aarch64,arm64,$(shell uname -m)))
MIRA_TGZ     := mira_$(MIRA_VERSION)_$(MIRA_OS)_$(MIRA_ARCH).tar.gz
MIRA_URL     := https://github.com/mirastacklabs-ai/mira-lab-core/releases/download/v$(MIRA_VERSION)

# Images are pinned by digest: update tag and digest together.
MDLINT_IMAGE     ?= davidanson/markdownlint-cli2:v0.24.2@sha256:c768e94d8bb161c449bde28f60656929ca1f02c3010a405f65c9cac71563a889
SHELLCHECK_IMAGE ?= koalaman/shellcheck:v0.10.0@sha256:2097951f02e735b613f4a34de20c40f937a6c8f18ecb170612c88c34517221fb
YAMLLINT_IMAGE   ?= cytopia/yamllint:latest@sha256:3e9eb827ab2b12a5ea5f49d4257bb3aca94bba9f1ba427c8bc7f2456385a5204
TAR_IMAGE        ?= debian:trixie-slim@sha256:faa19aad47c2bab02ff384beff2e98af8a452d6a089015a639b502e123d48979

# Docs image = pinned mkdocs-material (images/dev/docs/Dockerfile); it also runs the wiki generator (python3).
DOCS_IMAGE ?= mira-compute-dev-docs:local
DOCS_PORT  ?= 8000
# Grafana port of the tutor smoke: not the default, which another lab may hold.
MIRA_GRAFANA_PORT ?= 13003
WIKI_REF   ?= v$(VERSION)
# The lab the GUI and tutor helpers use.
LAB ?= m1
# Empty on Linux: the helpers then use the same (unnamed) context as a plain `mira lab start`.
CTX ?= $(if $(filter darwin,$(MIRA_OS)),colima-mira-lab)

UID_GID := $(shell id -u):$(shell id -g)
RUN      = $(DOCKER) run --rm --user $(UID_GID) -v "$(CURDIR)":/w -w /w

# m8 carries copies of these (lab:file under files/).
M8 := labs/m8-troubleshooting/files
SYNC_M8 := m1-process-lifecycle:src/Makefile m2-zombies:src/m2-spawner.c m2-zombies:m2-ctl \
  m3-signals:src/m3-svc.c m3-signals:m3-run m3-signals:m3-ctl m3-signals:check-stop.sh \
  m5-noisy-neighbour:src/m5-api.c m5-noisy-neighbour:src/m5-batch.c m5-noisy-neighbour:cg-init.sh \
  m5-noisy-neighbour:check-p99.sh m5-noisy-neighbour:check-p99-hold.sh m5-noisy-neighbour:check-batch.sh

.DEFAULT_GOAL := help
.PHONY: help lint lint-md lint-sh lint-yaml version-check contract-check sync-m8 sync-m8-check sync-rules sync-rules-check validate dev-mira \
        image image-smoke course.tar.gz verify docs-image docs-build docs-serve docs-leak-check wiki-test wiki \
        video-links video-urls tutor-smoke dash-check panel-check

help: ## Show this help
	@awk 'BEGIN{FS=":.*## "} /^[a-zA-Z0-9_.-]+:.*## /{printf "  \033[36m%-15s\033[0m %s\n",$$1,$$2}' $(MAKEFILE_LIST)

lint: lint-md lint-sh lint-yaml version-check contract-check sync-m8-check sync-rules-check validate docs-build docs-leak-check ## All checks

lint-md: ## Lint Markdown
	$(RUN) $(MDLINT_IMAGE) "**/*.md" "#site" "#wiki"

lint-sh: ## shellcheck tools/*.sh and every *.sh or sh-shebang script under labs/*/files
	@files="$$(for f in labs/*/files/*; do [ -f "$$f" ] || continue; \
	  case "$$f" in (*.sh) echo "$$f" ;; (*) if head -n1 "$$f" | grep -q '^#!.*sh'; then echo "$$f"; fi ;; esac; done)"; \
	echo "lint-sh:" $$files tools/*.sh; $(RUN) $(SHELLCHECK_IMAGE) -s sh $$files tools/*.sh

lint-yaml: ## Lint YAML
	$(RUN) $(YAMLLINT_IMAGE) --strict course.yaml $(wildcard labs/*/*.yaml labs/*/*.clab.yml .github/workflows/*.yml)

version-check: ## course.yaml version == every topology image tag (== TAG without "v" when TAG is set)
	@test -n "$(VERSION)" || { echo "FAIL: no version in course.yaml"; exit 1; }
	@rc=0; for f in labs/*/*.clab.yml; do \
	  tags="$$(sed -n 's|^ *image: *$(IMAGE):||p' "$$f")"; \
	  [ -n "$$tags" ] || { echo "FAIL: $$f does not use $(IMAGE):<version>"; rc=1; continue; }; \
	  for t in $$tags; do [ "$$t" = "$(VERSION)" ] || { echo "FAIL: $$f image tag $$t != $(VERSION)"; rc=1; }; done; \
	done; \
	if [ -n "$${TAG:-}" ] && [ "$${TAG#v}" != "$(VERSION)" ]; then echo "FAIL: tag $$TAG != version $(VERSION)"; rc=1; fi; \
	exit $$rc

contract-check: ## telemetry set, defaults.kind set, src/Makefile identical to m1's
	@rc=0; for d in labs/*/; do d=$${d%/}; \
	  grep -qE '^telemetry: (true|false)$$' $$d/lab.yaml || { echo "FAIL: $$d/lab.yaml needs 'telemetry: true' or 'telemetry: false'"; rc=1; }; \
	  awk '/^  [a-z]/ {d = ($$1 == "defaults:")} d && /^    kind: linux$$/ {ok=1} END {exit !ok}' $$d/*.clab.yml \
	    || { echo "FAIL: $$d topology needs topology.defaults.kind: linux"; rc=1; }; \
	  if [ -f $$d/files/src/Makefile ]; then cmp labs/m1-process-lifecycle/files/src/Makefile $$d/files/src/Makefile \
	    || { echo "FAIL: $$d/files/src/Makefile differs from m1's"; rc=1; }; fi; \
	done; exit $$rc

sync-m8: ## Copy the m2, m3, m5 files into m8
	@for p in $(SYNC_M8); do src=labs/$${p%%:*}/files/$${p#*:}; dst=$(M8)/$${p#*:}; \
	  mkdir -p "$$(dirname "$$dst")" && cp "$$src" "$$dst" && echo "$$src -> $$dst" || exit 1; done

sync-m8-check: ## Fail if m8's copies drifted (skips source labs that are not there yet)
	@[ -d labs/m8-troubleshooting ] || exit 0; rc=0; for p in $(SYNC_M8); do \
	  [ -d labs/$${p%%:*} ] || continue; \
	  cmp labs/$${p%%:*}/files/$${p#*:} $(M8)/$${p#*:} || { echo "FAIL: $(M8)/$${p#*:} drifted: make sync-m8"; rc=1; }; \
	done; exit $$rc

sync-rules: ## Put teacher/session-rules.md at the top of every labs/*/teacher.md
	sh tools/sync-rules.sh

sync-rules-check: ## Fail if a teacher.md drifted from teacher/session-rules.md
	sh tools/sync-rules.sh --check

validate: dev-mira ## core's own validation of every lab
	MIRA_LAB_HOME="$(LAB_HOME)/validate" $(MIRA) course add ./

dev-mira: $(MIRA) ## Download mira into .dev/ (checksum verified)

$(MIRA):
	mkdir -p .dev/dl
	cd .dev/dl && curl -fsSL -o $(MIRA_TGZ) $(MIRA_URL)/$(MIRA_TGZ) \
	  && curl -fsSL -o checksums.txt $(MIRA_URL)/checksums.txt \
	  && grep ' $(MIRA_TGZ)$$' checksums.txt | shasum -a 256 -c - \
	  && tar -xzf $(MIRA_TGZ) mira && mv mira ../mira

image: ## Build the node image and put it where labs run (controller only)
	$(DOCKER) build -t $(IMAGE):$(VERSION) images/node
	@if [ "$(DOCKER)" != "$(LAB_DOCKER)" ]; then echo "load into: $(LAB_DOCKER)"; \
	  $(DOCKER) save $(IMAGE):$(VERSION) | $(LAB_DOCKER) load; fi

image-smoke: ## Smoke test the node image where labs run
	$(LAB_DOCKER) run --rm --privileged $(IMAGE):$(VERSION) sh -c 'perf stat -e cpu-clock true && strace -o /dev/null true && pidstat 1 1 && stress-ng --version && gcc --version && command -v flamegraph.pl && command -v stackcollapse-perf.pl && test "$$(cat /proc/1/comm)" = tini'

course.tar.gz: ## Package the course
	$(RUN) -e SOURCE_DATE_EPOCH=$(shell git log -1 --format=%ct) $(TAR_IMAGE) sh -c \
	  'tar --sort=name --owner=0 --group=0 --numeric-owner --mtime=@$$SOURCE_DATE_EPOCH --exclude=.DS_Store -czf course.tar.gz course.yaml labs $(wildcard teacher dashboards) LICENSE README.md'

verify: dev-mira ## Replay every lab (start, check, solution, check, destroy)
	MIRA_LAB_HOME="$(LAB_HOME)" $(MIRA) course add ./
	MIRA_LAB_HOME="$(LAB_HOME)" MIRA_DOCKER_CONTEXT=$(LAB_CONTEXT) $(MIRA) lab verify --all --course compute --verbose

docs-image: ## Build the docs image (mkdocs-material)
	$(DOCKER) build -q -t $(DOCS_IMAGE) images/dev/docs >/dev/null

docs-build: docs-image ## Build docs into site/ with --strict
	$(DOCKER) run --rm --user $(UID_GID) -v "$(CURDIR)":/docs $(DOCS_IMAGE) build --strict

docs-serve: docs-image ## Preview docs at http://localhost:8000
	$(DOCKER) run --rm --user $(UID_GID) -p 127.0.0.1:$(DOCS_PORT):8000 -v "$(CURDIR)":/docs $(DOCS_IMAGE) serve -a 0.0.0.0:8000

docs-leak-check: ## Fail if docs/, dashboards/ or a task sheet could give away an answer
	@rc=0; \
	bad="$$(grep -rnE -e '-{2,}8<-{2,}' docs --include='*.md' --exclude-dir=plans \
	  | grep -vE -e '-{2,}8<-{2,} +"(labs/[a-z0-9-]+/README\.md|CHANGELOG\.md)" *$$')"; \
	[ -z "$$bad" ] || { echo "FAIL: snippet target is not a lab README:"; echo "$$bad"; rc=1; }; \
	bad="$$(grep -rnE 'solution\.md|teacher\.md|teacher/answers' docs --exclude-dir=plans)"; \
	[ -z "$$bad" ] || { echo "FAIL: docs/ names an answer file:"; echo "$$bad"; rc=1; }; \
	tokens="$$(grep -vE '^(#|$$)' tools/leak-tokens.txt)"; \
	[ -n "$$tokens" ] || { echo "FAIL: tools/leak-tokens.txt is missing or empty"; exit 1; }; \
	bad="$$(grep -n 'regex:' $(wildcard labs/*/lab.yaml) | grep -F -e "$$tokens")"; \
	[ -z "$$bad" ] || { echo "FAIL: an expect.regex holds an answer (a failed check prints it):"; echo "$$bad"; rc=1; }; \
	bad="$$(for f in $(wildcard labs/*/lab.yaml); do awk '/^solution:/ {exit} \
	  {match($$0, /^ */); i = RLENGTH} on && (i > ind || $$0 ~ /^ *$$/ || (i == ind && $$0 ~ /^ *- /)) {print FILENAME ":" FNR ":" $$0; next} {on = 0} \
	  /^ *(title|summary|desc|hints):/ {on = 1; ind = i; print FILENAME ":" FNR ":" $$0}' "$$f"; done | grep -F -e "$$tokens")"; \
	[ -z "$$bad" ] || { echo "FAIL: learner-facing lab.yaml text holds an answer:"; echo "$$bad"; rc=1; }; \
	paths="docs README.md CHANGELOG.md $(wildcard labs/*/README.md dashboards)"; \
	bad="$$(printf '%s\n' "$$tokens" | grep -rnF -f - $$paths --exclude-dir=plans)"; \
	[ -z "$$bad" ] || { echo "FAIL: leak token found:"; echo "$$bad"; rc=1; }; \
	exit $$rc

WIKI_RUN = $(DOCKER) run --rm --user $(UID_GID) -e HOME=/tmp -v "$(CURDIR)":/docs -w /docs --entrypoint python3 $(DOCS_IMAGE)

wiki-test: docs-image ## Unit tests of the wiki generator (tools/wiki)
	$(WIKI_RUN) -B -m unittest discover -s tools/wiki -t tools/wiki -v

wiki: docs-image ## Generate the GitHub wiki pages from docs/ into wiki/
	$(WIKI_RUN) -B tools/wiki/build_wiki.py --out wiki --ref "$(WIKI_REF)" --commit "$(shell git rev-parse --short HEAD 2>/dev/null)"

video-links: ## List the video and playlist placeholders in docs/
	@grep -rnE '<!-- (video: [a-z0-9]+|playlist) -->' docs --include='*.md' --exclude-dir=plans

video-urls: ## Print the panel and dashboard URLs of the running lab (LAB=m1 CTX=... MIRA_LAB_HOME=...)
	MIRA_LAB_HOME="$${MIRA_LAB_HOME:-$(LAB_HOME)}" LAB="$(LAB)" CTX="$(CTX)" MIRA="$(MIRA)" sh tools/video-urls.sh

tutor-smoke: dev-mira ## Drive `mira mcp` without a model (CTX=...)
	MIRA_LAB_HOME="$(LAB_HOME)/tutor-smoke" MIRA_GRAFANA_PORT="$(MIRA_GRAFANA_PORT)" CTX="$(CTX)" MIRA="$(MIRA)" sh tools/tutor-smoke.sh

dash-check: ## Every dashboard query of LAB returns data (lab running; MIRA_LAB_HOME=<its home>, default .dev/home)
	MIRA_LAB_HOME="$${MIRA_LAB_HOME:-$(LAB_HOME)}" CTX="$(CTX)" MIRA="$(MIRA)" sh tools/dash-check.sh "$(LAB)"

panel-check: ## Check the panel API of LAB (lab running; MIRA_LAB_HOME=<its home>, default .dev/home)
	MIRA_LAB_HOME="$${MIRA_LAB_HOME:-$(LAB_HOME)}" CTX="$(CTX)" MIRA="$(MIRA)" sh tools/panel-check.sh "$(LAB)"
