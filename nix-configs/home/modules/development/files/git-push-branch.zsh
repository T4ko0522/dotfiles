#!/usr/bin/env zsh
git push origin $(git rev-parse --abbrev-ref HEAD) "$@"
