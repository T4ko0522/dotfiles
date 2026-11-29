#!/usr/bin/env zsh
git pull origin $(git rev-parse --abbrev-ref HEAD) "$@"
