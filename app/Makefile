# ── trale build helpers ────────────────────────────────────────────────
# Use `make run` / `make build` instead of raw flutter commands to ensure
# all code-generation steps run first.

SHELL := /bin/bash
export PATH := $(HOME)/.flutter-sdk/flutter/bin:$(PATH)

CHANGELOG_SRC := ../CHANGELOG.md
CHANGELOG_GEN := lib/core/changelog.g.dart

# Screenshot tour settings (override on the command line, e.g.
# `make screenshots FORM_FACTOR=tablet THEMES=water DEVICE=emulator-5556`).
# FORM_FACTOR is phone, foldable or tablet and must match the device.
DEVICE ?= emulator-5554
FORM_FACTOR ?= phone
THEMES ?= water,berry,forest,amber
STORE_SHOTS := build/store_screenshots
# Every tour takes place on the same Sunday morning, so that its shots change
# only with the app: 2026-08-16 08:00, demoDay in screenshot_data.dart.
# Without clearing the log, flutter drive connects to the tour before, which took
# place at the same time.
ADB_SHELL := adb -s $(DEVICE) shell
SET_CLOCK := $(ADB_SHELL) "settings put global auto_time 0 && \
	settings put global auto_time_zone 0 && \
	cmd alarm set-timezone Europe/Berlin && \
	cmd alarm set-time 1786860000000 && logcat -c"
RESET_CLOCK := $(ADB_SHELL) "settings put global auto_time 1 && \
	settings put global auto_time_zone 1"

# ── Code generation ───────────────────────────────────────────────────

## Regenerate changelog.g.dart from ../CHANGELOG.md
$(CHANGELOG_GEN): $(CHANGELOG_SRC) lib/core/changelog.dart
	dart run quantumphysique:generate_changelog

## Regenerate Hive type adapters
.PHONY: hive
hive:
	flutter packages pub run build_runner build

## Run all code generators
.PHONY: generate
generate: $(CHANGELOG_GEN)

# ── Flutter commands (with auto-generation) ───────────────────────────

.PHONY: run
run: $(CHANGELOG_GEN)
	flutter run

# One run per ABI, as on F-Droid: NativeAssetsManifest.json lists every ABI of
# the run, so APKs from a joint run do not reproduce there.
ANDROID_PLATFORMS := android-arm android-arm64 android-x64

.PHONY: build
build: $(CHANGELOG_GEN)
	for platform in $(ANDROID_PLATFORMS); do \
		flutter build apk --split-per-abi --release \
			--target-platform=$$platform || exit 1; \
	done

# The code of the arm64 APK (build number, then ABI digit 3, see build.gradle):
# with a lower one Android refuses to switch here from F-Droid, as a downgrade.
BUNDLE_VERSION_CODE := $(shell sed -n -E 's/^version: .*\+([0-9]+)$$/\13/p' pubspec.yaml)

.PHONY: build-aab
build-aab: $(CHANGELOG_GEN)
	flutter build appbundle --release --build-number=$(BUNDLE_VERSION_CODE)

# Override for a jar: BUNDLETOOL="java -jar /path/to/bundletool-all.jar"
BUNDLETOOL ?= bundletool
KEY_PROPERTIES := android/key.properties
APP_VERSION := $(shell sed -n -E 's/^version: ([0-9.]+)\+.*/\1/p' pubspec.yaml)
AAB := build/app/outputs/bundle/release/app-release.aab
APKS_DIR := build/app/outputs/apks
APKS := $(APKS_DIR)/trale-$(APP_VERSION).apks

## Build the APK set (.apks) for Accrescent from the signed release bundle.
## Needs bundletool and android/key.properties. Recipe is silenced so the
## keystore passwords never reach the terminal or CI log.
# Universal mode: Accrescent reads the minSdk of bundletool 1.18.3's
# SDK-targeted variants as targetSdk (accrescent/accrescent#815).
.PHONY: build-apks
build-apks: build-aab
	@mkdir -p $(APKS_DIR)
	@KS=$$(sed -n 's/^storeFile=//p' $(KEY_PROPERTIES)); \
	case "$$KS" in /*) ;; *) KS="android/$$KS";; esac; \
	echo "$(BUNDLETOOL) build-apks --mode=universal --bundle=$(AAB) --output=$(APKS)"; \
	$(BUNDLETOOL) build-apks \
		--mode=universal \
		--bundle=$(AAB) \
		--output=$(APKS) \
		--overwrite \
		--ks="$$KS" \
		--ks-key-alias="$$(sed -n 's/^keyAlias=//p' $(KEY_PROPERTIES))" \
		--ks-pass="pass:$$(sed -n 's/^storePassword=//p' $(KEY_PROPERTIES))" \
		--key-pass="pass:$$(sed -n 's/^keyPassword=//p' $(KEY_PROPERTIES))"

.PHONY: analyze
analyze: $(CHANGELOG_GEN)
	flutter analyze

.PHONY: test
test: $(CHANGELOG_GEN)
	flutter test

.PHONY: coverage
coverage: $(CHANGELOG_GEN)
	flutter test --coverage
	@echo "Coverage data written to coverage/lcov.info"
	@command -v genhtml >/dev/null 2>&1 && \
		genhtml coverage/lcov.info -o coverage/html && \
		echo "HTML report: coverage/html/index.html" || \
		echo "(install lcov for HTML report)"

# ── Screenshots ───────────────────────────────────────────────────────

## Capture app screenshots for every theme in light and dark mode.
## Output goes to
## ../screenshots/<form factor>/<theme>/<light|dark>/<NN_screen>.png.
## Built in profile mode so the debug banner stays out of the images.  The
## capture is a PixelCopy of the app window, so no Android system chrome
## (status bar, navigation bar) ends up in the result.
.PHONY: screenshots
screenshots: $(CHANGELOG_GEN)
	$(SET_CLOCK)
	trap '$(RESET_CLOCK)' EXIT; flutter drive \
		--profile \
		--driver=test_driver/screenshot_driver.dart \
		--target=integration_test/screenshots_test.dart \
		--device-id=$(DEVICE) \
		--dart-define=SCREENSHOT_FORM_FACTOR=$(FORM_FACTOR) \
		--dart-define=SCREENSHOT_THEMES=$(THEMES)
	dart run tool/keep_unchanged_shots.dart ../screenshots/$(FORM_FACTOR)
	@echo "Screenshots written to ../screenshots/$(FORM_FACTOR)/"

## Regenerate the phone screenshots and the feature graphic of the store listing,
## in every language of its texts: captured on DEVICE, then composed.
.PHONY: store-screenshots
store-screenshots: $(CHANGELOG_GEN)
	rm -rf $(STORE_SHOTS)
	$(SET_CLOCK)
	trap '$(RESET_CLOCK)' EXIT; SCREENSHOT_DIR=$(STORE_SHOTS) flutter drive \
		--profile \
		--driver=test_driver/screenshot_driver.dart \
		--target=integration_test/screenshots_test.dart \
		--device-id=$(DEVICE) \
		--dart-define=SCREENSHOT_FORM_FACTOR=phone \
		--dart-define=SCREENSHOT_STORE=true
	$(MAKE) store-frames

## Compose the store screenshots from the shots captured last, and the feature
## graphic.
.PHONY: store-frames
store-frames:
	SCREENSHOT_DIR=$(STORE_SHOTS) flutter test tool/store_screenshots.dart
	dart run tool/keep_unchanged_shots.dart ../fastlane/metadata/android

.PHONY: format
format:
	find lib test -name '*.dart' ! -name '*.g.dart' | xargs dart format

.PHONY: format-check
format-check:
	dart format --set-exit-if-changed .

.PHONY: install-hooks
install-hooks:
	git -C .. config core.hooksPath .githooks
	@echo "Pre-commit hooks installed (using ../.githooks)."

.PHONY: clean
clean:
	flutter clean

.PHONY: help
help:
	@echo "Available targets:"
	@echo "  make run        – generate + flutter run"
	@echo "  make build      – generate + flutter build apk"
	@echo "  make build-aab  – generate + flutter build appbundle"
	@echo "  make build-apks – build-aab + bundletool APK set for Accrescent"
	@echo "  make analyze    – generate + flutter analyze"
	@echo "  make test       – generate + flutter test"
	@echo "  make coverage   – generate + flutter test --coverage"
	@echo "  make screenshots – capture screenshots into ../screenshots/"
	@echo "  make store-screenshots – capture and compose the images of the store listing"
	@echo "  make format     – dart format ."
	@echo "  make format-check – dart format --set-exit-if-changed"
	@echo "  make install-hooks – install git pre-commit hooks"
	@echo "  make generate   – run all code generators"
	@echo "  make hive       – regenerate Hive adapters"
	@echo "  make clean      – flutter clean"
