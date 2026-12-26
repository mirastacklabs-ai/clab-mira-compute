# Changelog

## 0.2.2

Needs mira-lab-core 0.3.0 or newer.

### Fixed

- M8 docs: whether equal weights or weight 10 is enough is kernel-dependent. The checks and thresholds are unchanged.
- The M5 and M8 solution steps take the best read over 30 s, so a single spike on a CI runner can't fail the replay.
  The learner's check is unchanged.
- The node image is tagged `0.2.2`. It is built from the same Dockerfile as `0.2.1`.

## 0.2.1

Needs mira-lab-core 0.3.0 or newer.

### Fixed

- M5 docs: equal weights is kernel-dependent. The checks and thresholds are unchanged.
- The node image is tagged `0.2.1`. It is built from the same Dockerfile as `0.2.0`.

## 0.2.0

Needs mira-lab-core 0.3.0 or newer. On 0.2.0, stay on course 0.1.0.

### Added

- AI tutor support: a course brief for the tutor, a read-only command allowlist, and notes for every lab.
- Telemetry: every lab but M5 starts with a host exporter, VictoriaMetrics and Grafana, with an overview board and one
  board per lab. The lab panel frames the overview board. M5 runs without telemetry: its timing margin needs a quiet VM.
- A documentation site, also published to the GitHub wiki.
- `make video-urls`, `make dash-check`, `make panel-check` and `make tutor-smoke`.

### Changed

- The node image is tagged `0.2.0`. It is built from the same Dockerfile as `0.1.0`.

### Fixed

- READMEs and solutions no longer use `mira lab shell`, which does not exist. They give the `docker exec` line.
- M2 and M4: the commands that count stuck processes no longer exit 1 when the count is 0.
- M1: the README now says how the processes get their names, and how to see it.

## 0.1.0

First release: labs M1 to M8, the node image and the instructor kit.
