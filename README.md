# openclaw-skill-repo-template

A reusable repo skeleton for publishing OpenClaw skills to ClawHub with:

- local package validation
- GitHub Actions publish workflow
- direct registry publish script with clear diagnostics
- starter skill template
- support for both **single-skill** and **multi-skill** repos

## Repo layout

- `skills/` — actual skills to package/publish
- `template/skill/` — starter skill folder to copy/rename
- `scripts/package-all.sh` — package one skill or all skills into `dist/`
- `scripts/publish-all.sh` — publish one skill or all skills to ClawHub
- `.github/workflows/publish-clawhub.yml` — manual publish workflow

## Single-skill usage

Put one skill under `skills/<your-skill-name>`.

Package:

```bash
./scripts/package-all.sh
```

Publish:

```bash
VERSION=0.1.0 \
SKILL_DIR="skills/your-skill-name" \
SLUG_DEFAULT="your-skill-name" \
NAME_DEFAULT="Your Skill Name" \
./scripts/publish-all.sh
```

## Multi-skill usage

Put multiple skill folders under `skills/`.

Package all:

```bash
./scripts/package-all.sh
```

Publish all:

```bash
VERSION=0.1.0 ./scripts/publish-all.sh
```

Default multi-skill behavior:

- slug = `<slug_prefix><folder-name>`
- display name = `<folder-name>`

## Required secret

- `CLAWHUB_TOKEN`
