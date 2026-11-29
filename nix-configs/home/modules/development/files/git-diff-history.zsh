#!/usr/bin/env zsh
git hist | fzf | awk '{print $2}' | xargs -I {} git diff {}^ {} "$@"
